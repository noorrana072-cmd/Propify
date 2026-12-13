import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:propify/api_constants.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'dart:async';
import 'package:propify/utils/app_event_bus.dart';
import 'package:propify/utils/time_utils.dart';

class UnifiedNotificationScreen extends StatefulWidget {
  const UnifiedNotificationScreen({super.key});

  @override
  State<UnifiedNotificationScreen> createState() => _UnifiedNotificationScreenState();
}

class _UnifiedNotificationScreenState extends State<UnifiedNotificationScreen> {
  bool _isLoading = true;
  List<dynamic> _notifications = [];
  StreamSubscription? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();

    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _fetchNotifications();
    });
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    super.dispose();
  }

  Future<void> _fetchNotifications() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? '';

      final res = await http.get(Uri.parse("${ApiConstants.apiUrl}owner/notifications?user_id=$userId"));
      
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          List allNotifs = data['data'] ?? [];
          _notifications = allNotifs.where((n) {
             final type = (n['type'] ?? '').toString();
             final title = (n['title'] ?? '').toString();
             return type != 'chat_message' && title.toLowerCase() != 'new message';
          }).toList();
        });
      }
    } catch (e) {
      debugPrint("Error fetching notifications: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _deriveRoleFromType(String type) {
    type = type.toLowerCase();
    if (type.contains('owner') || type.contains('property')) return 'Owner';
    if (type.contains('manager') || type.contains('maintenance')) return 'Manager';
    if (type.contains('renter') || type.contains('lease') || type.contains('payment')) return 'Renter';
    if (type.contains('vendor') || type.contains('job')) return 'Vendor';
    return 'System';
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'Owner': return const Color(0xFF6B8CA8);
      case 'Manager': return const Color(0xFF8EB397);
      case 'Renter': return const Color(0xFFC7A27C);
      case 'Vendor': return const Color(0xFF8E7CC3);
      default: return Colors.grey;
    }
  }

  IconData _getRoleIcon(String role) {
    switch (role) {
      case 'Owner': return Icons.real_estate_agent;
      case 'Manager': return Icons.admin_panel_settings;
      case 'Renter': return Icons.home;
      case 'Vendor': return Icons.handyman;
      default: return Icons.notifications;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text("Activities", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF2CA363)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2CA363)))
          : _notifications.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _fetchNotifications,
                  color: const Color(0xFF2CA363),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _notifications.length,
                    itemBuilder: (context, index) {
                      final notif = _notifications[index];
                      final bool isRead = notif['is_read'] == true || notif['is_read'] == 1;
                      final type = notif['type'] ?? 'general';
                      final derivedRole = _deriveRoleFromType(type);
                      final roleColor = _getRoleColor(derivedRole);

                      // Format date safely using AppTimeUtils
                      String timeStr = AppTimeUtils.formatTimeAgo(notif['created_at']);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isRead ? Colors.white : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isRead ? Colors.grey.shade200 : Colors.blue.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: roleColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(_getRoleIcon(derivedRole), size: 12, color: roleColor),
                                        const SizedBox(width: 4),
                                        Text(
                                          derivedRole.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: roleColor,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    timeStr,
                                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                notif['title'] ?? 'Notification',
                                style: TextStyle(
                                  fontWeight: isRead ? FontWeight.w600 : FontWeight.bold,
                                  fontSize: 15,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                notif['message'] ?? '',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset('assets/Home.json', width: 120, height: 120, repeat: false),
          const SizedBox(height: 16),
          Text(
            "No Notifications Yet",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            "You're all caught up across your roles.",
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
