import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'package:propify/utils/time_utils.dart';

// â”€â”€â”€ Theme Colors (matches Renter AppColors) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const _kNavy      = Color(0xFF6B8CA8);
const _kCyan      = Color(0xFFBACBD4);
const _kAqua      = Color(0xFFB0C4D4);
const _kSky       = Color(0xFF94ABC0);
const _kBg        = Color(0xFFF6F8F9);
const _kCard      = Color(0xFFFFFFFF);
const _kDivider   = Color(0xFFDDE3E8);
const _kTextHead  = Color(0xFF333D47);
const _kTextMuted = Color(0xFF7A8B99);
const _kSuccess   = Color(0xFF22C55E);
const _kWarning   = Color(0xFFF59E0B);


class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<NotificationItem> notifications = [];
  bool isLoading = true;
  bool isMarkingRead = false;
  String? renterId;
  Timer? _pollingTimer;
  StreamSubscription? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _initAndLoad();
    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _fetchNotifications(silent: true);
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _eventSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initAndLoad() async {
    await _loadRenterId();
    await _fetchNotifications();
    if (notifications.any((n) => !n.isRead)) {
      await _markAllAsRead(showFeedback: false);
    }
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchNotifications(silent: true);
    });
  }

  Future<void> _loadRenterId() async {
    final prefs = await SharedPreferences.getInstance();
    renterId =
        prefs.getString('user_id') ?? prefs.getInt('user_id')?.toString();
  }

  // ✅ API 1 — GET notifications
  Future<void> _fetchNotifications({bool silent = false}) async {
    if (renterId == null || renterId!.isEmpty) {
      if (mounted) setState(() => isLoading = false);
      return;
    }
    try {
      if (!silent && mounted) setState(() => isLoading = true);

      final response = await http.get(
        Uri.parse(
          '${ApiConstants.apiUrl}renter/notifications'
          '?renter_id=$renterId',
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> items = [];
        if (data is List) {
          items = data;
        } else if (data['notifications'] is List) {
          items = data['notifications'];
        } else if (data['data'] is List) {
          items = data['data'];
        }
        if (mounted) {
          setState(() {
            notifications = items
                .map((e) => NotificationItem.fromJson(e))
                .toList();
            isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // ✅ API 2 — POST mark all as read
  Future<void> _markAllAsRead({bool showFeedback = true}) async {
    if (renterId == null || renterId!.isEmpty) {
      if (showFeedback && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to mark notifications as read'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    if (isMarkingRead) return;
    if (mounted) setState(() => isMarkingRead = true);

    try {
      final requestBody = jsonEncode({'renter_id': renterId});
      final response = await http.post(
        Uri.parse('${ApiConstants.apiUrl}renter_notifications_read'),
        headers: {'Content-Type': 'application/json'},
        body: requestBody,
      );

      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            for (var n in notifications) {
              n.isRead = true;
            }
          });
        }
        AppEventBus().fire(AppEvent('notification'));
        if (showFeedback && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('All notifications marked as read'),
              backgroundColor: _kSuccess,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        final errorData = jsonDecode(response.body);
        if (showFeedback && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorData['message'] ?? 'Failed to mark as read'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (showFeedback && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isMarkingRead = false);
    }
  }

  Future<void> _markOneAsRead(NotificationItem n) async {
    if (n.isRead || renterId == null) return;
    setState(() => n.isRead = true);
    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.apiUrl}renter_notifications_read'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'renter_id': renterId,
          'notification_ids': [n.id],
        }),
      );
      if (response.statusCode == 200) {
        AppEventBus().fire(AppEvent('notification'));
      }
    } catch (_) {}
  }

  bool get _hasUnread => notifications.any((n) => !n.isRead);

  List<NotificationItem> get _today => notifications
      .where((n) => DateTime.now().difference(n.time).inHours < 24)
      .toList();

  List<NotificationItem> get _thisWeek => notifications.where((n) {
    final diff = DateTime.now().difference(n.time);
    return diff.inHours >= 24 && diff.inDays < 7;
  }).toList();

  List<NotificationItem> get _older => notifications
      .where((n) => DateTime.now().difference(n.time).inDays >= 7)
      .toList();

  String _formatTime(DateTime time) {
    return AppTimeUtils.formatTimeAgo(time);
  }

  // â”€â”€â”€ Icon per notification type â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  IconData _iconFor(NotificationType t) {
    switch (t) {
      case NotificationType.rent:        return Icons.home_rounded;
      case NotificationType.maintenance: return Icons.build_rounded;
      case NotificationType.payment:     return Icons.payment_rounded;
      case NotificationType.application: return Icons.assignment_rounded;
      default:                           return Icons.notifications_rounded;
    }
  }

  Color _colorFor(NotificationType t) {
    switch (t) {
      case NotificationType.rent:        return _kCyan;
      case NotificationType.maintenance: return _kWarning;
      case NotificationType.payment:     return _kSuccess;
      case NotificationType.application: return _kAqua;
      default:                           return _kSky;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: _buildAppBar(),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: _kCyan),
            )
          : notifications.isEmpty
          ? _buildEmpty()
          : RefreshIndicator(
              onRefresh: _fetchNotifications,
              color: _kCyan,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 30),
                children: [
                  if (_today.isNotEmpty) ...[
                    _sectionLabel('TODAY'),
                    ..._today.asMap().entries.map(
                      (e) => _buildRow(e.value, e.key == _today.length - 1),
                    ),
                  ],
                  if (_thisWeek.isNotEmpty) ...[
                    _sectionLabel('THIS WEEK'),
                    ..._thisWeek.asMap().entries.map(
                      (e) => _buildRow(e.value, e.key == _thisWeek.length - 1),
                    ),
                  ],
                  if (_older.isNotEmpty) ...[
                    _sectionLabel('OLDER'),
                    ..._older.asMap().entries.map(
                      (e) => _buildRow(e.value, e.key == _older.length - 1),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  // âœ… AppBar â€” Deep Navy + Cyan gradient
  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            decoration: BoxDecoration(
              color: _kCyan.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: _kCyan, size: 18),
          ),
        ),
      ),
      title: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          const Text(
            'Notifications',
            style: TextStyle(
              color: _kTextHead,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF047857).withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF047857).withOpacity(0.3), width: 1),
            ),
            child: const Text(
              "Renter",
              style: TextStyle(
                color: Color(0xFF047857),
                fontSize: 10,
                fontWeight: FontWeight.bold,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: isMarkingRead
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                )
              : Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _hasUnread ? _markAllAsRead : null,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: _hasUnread ? _kCyan : _kDivider,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        color: _hasUnread
                            ? _kCyan.withOpacity(0.18)
                            : Colors.transparent,
                      ),
                      child: Text(
                        'Mark all read',
                        style: TextStyle(
                          color: _hasUnread ? _kCyan : _kTextMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  // â”€â”€â”€ Empty state â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: _kCyan.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_none_rounded,
                size: 44, color: _kCyan),
          ),
          const SizedBox(height: 16),
          const Text(
            'No notifications',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _kTextHead,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "You're all caught up!",
            style: TextStyle(color: _kTextMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // â”€â”€â”€ Section label â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _sectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: _kTextMuted,
          letterSpacing: 1.6,
        ),
      ),
    );
  }

  // â”€â”€â”€ Notification row â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildRow(NotificationItem n, bool isLast) {
    final unread = !n.isRead;
    final iconColor = _colorFor(n.type);
    final icon = _iconFor(n.type);

    return GestureDetector(
      onTap: () => _markOneAsRead(n),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 0),
        decoration: BoxDecoration(
          color: unread ? _kCard : _kCard.withOpacity(0.7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: unread ? _kCyan.withOpacity(0.25) : _kDivider,
            width: unread ? 1.5 : 1,
          ),
          boxShadow: unread
              ? [
                  BoxShadow(
                    color: _kCyan.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon avatar
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 14),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            n.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: unread
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              color: unread ? _kTextHead : _kTextMuted,
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: _kCyan,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n.message,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: unread
                            ? const Color(0xFF4A6070)
                            : _kTextMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatTime(n.time),
                      style: TextStyle(
                        fontSize: 11,
                        color: unread ? _kCyan : _kTextMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// â”€â”€â”€ Models â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

enum NotificationType { rent, maintenance, application, payment, general }

class NotificationItem {
  final int id;
  final String title;
  final String message;
  final DateTime time;
  final NotificationType type;
  bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.type,
    this.isRead = false,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: int.tryParse(json['id'].toString()) ?? 0,
      title: json['title'] ?? json['notification_title'] ?? 'Notification',
      message:
          json['message'] ?? json['notification_message'] ?? json['body'] ?? '',
      time: AppTimeUtils.parseServerDateTime(json['created_at'] ?? json['date']),
      type: _parseType(json['type'] ?? json['notification_type'] ?? ''),
      isRead:
          (json['is_read'] == 1) ||
          (json['is_read'] == true) ||
          (json['read'] == 1) ||
          (json['read'] == true),
    );
  }

  static NotificationType _parseType(dynamic raw) {
    final t = raw.toString().toLowerCase();
    if (t.contains('rent')) return NotificationType.rent;
    if (t.contains('maintenance') || t.contains('repair')) {
      return NotificationType.maintenance;
    }
    if (t.contains('payment') || t.contains('paid')) {
      return NotificationType.payment;
    }
    if (t.contains('application') ||
        t.contains('approved') ||
        t.contains('rejected')) {
      return NotificationType.application;
    }
    return NotificationType.general;
  }
}




