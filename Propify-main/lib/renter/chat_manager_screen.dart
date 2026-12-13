import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'chat_thread_screen.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'package:propify/utils/time_utils.dart';
import 'dart:async';

class ChatManagerScreen extends StatefulWidget {
  final bool showAppBar;
  const ChatManagerScreen({super.key, this.showAppBar = false});

  @override
  State<ChatManagerScreen> createState() => _ChatManagerScreenState();
}

class _ChatManagerScreenState extends State<ChatManagerScreen> {
  bool _isLoading = true;
  List<dynamic> _managersList = [];
  List<dynamic> _systemMessages = [];
  String? _error;
  String _renterId = '';
  StreamSubscription? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _loadRenterIdAndInit();
    
    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _fetchChatList(silent: true);
    });
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    super.dispose();
  }

  // SharedPreferences se renter_id lo (user_id jo login ke baad save hoti hai)
  Future<void> _loadRenterIdAndInit() async {
    final prefs = await SharedPreferences.getInstance();
    final id =
        prefs.getString('user_id') ?? prefs.getInt('user_id')?.toString() ?? '';
    setState(() => _renterId = id);
    _loadCacheAndFetch();
  }

  Future<void> _loadCacheAndFetch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'cache_renter_chat_list_$_renterId';
      final cached = prefs.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        final decoded = jsonDecode(cached);
        if (mounted && decoded is Map) {
          setState(() {
            _managersList = decoded['managers'] ?? [];
            _systemMessages = decoded['system_messages'] ?? [];
            _isLoading = false;
          });
        }
      }
    } catch (_) {}
    _fetchChatList(silent: _managersList.isNotEmpty || _systemMessages.isNotEmpty);
  }

  // API No.1 — renter_chat_list
  Future<void> _fetchChatList({bool silent = false}) async {
    try {
      if (!silent && _managersList.isEmpty) {
        setState(() {
          _error = null;
          _isLoading = true;
        });
      }

      if (_renterId.isEmpty) {
        setState(() {
          _error = 'User not logged in';
          _isLoading = false;
        });
        return;
      }

      final uri = Uri.parse(
        '${ApiConstants.apiUrl}renter_chat_list'
        '?renter_id=$_renterId',
      );

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('cache_renter_chat_list_$_renterId', jsonEncode({
            'managers': data['managers'] ?? [],
            'system_messages': data['system_messages'] ?? [],
          }));
        } catch (_) {}

        if (mounted) {
          setState(() {
            _managersList = data['managers'] ?? [];
            _systemMessages = data['system_messages'] ?? [];
            _isLoading = false;
            _error = null;
          });
        }
      } else if (mounted && _managersList.isEmpty) {
        setState(() {
          _error = 'Failed to load data';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted && _managersList.isEmpty) {
        setState(() {
          _error = 'Error: $e';
          _isLoading = false;
        });
      }
    }
  }

  String _formatTime(String? dateTimeStr) {
    return AppTimeUtils.formatChatDateOrTime(dateTimeStr);
  }

  IconData _getSystemIcon(String? type) {
    switch (type) {
      case 'rent_reminder':
        return Icons.receipt_long;
      case 'maintenance_update':
        return Icons.build;
      case 'payment':
        return Icons.payment;
      case 'assignment_accepted':
        return Icons.check_circle;
      case 'assignment_declined':
        return Icons.cancel;
      default:
        return Icons.notifications;
    }
  }

  Color _getSystemIconColor(String? type) {
    switch (type) {
      case 'rent_reminder':
        return const Color(0xFFF59E0B);
      case 'maintenance_update':
        return const Color(0xFFBACBD4);
      case 'payment':
        return const Color(0xFF94ABC0);
      case 'assignment_accepted':
        return const Color(0xFF394965);
      case 'assignment_declined':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F9),
      appBar: widget.showAppBar ? AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE5EFF5)),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF212E43), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34, height: 34,
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Color(0xFF394965),
                shape: BoxShape.circle,
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 8),
            const Text('Chat',
              style: TextStyle(color: Color(0xFF212E43), fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Poppins'),
              overflow: TextOverflow.ellipsis
            ),
          ],
        ),
      ) : null,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFBACBD4)),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, color: Color(0xFF7A8B99), size: 48),
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Color(0xFF7A8B99))),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchChatList,
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: const Text('Retry', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF394965)),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchChatList,
      color: const Color(0xFF394965),
      child: (_managersList.isEmpty && _systemMessages.isEmpty)
          ? ListView(
              children: [
                const SizedBox(height: 120),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 80, height: 80,
                        decoration: BoxDecoration(
                          color: const Color(0xFF394965).withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF394965), size: 38),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No chats available',
                        style: TextStyle(
                          color: Color(0xFF212E43),
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Once you message an owner or manager,\nyour chats will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF7A8899), fontSize: 13, fontFamily: 'Poppins'),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                if (_managersList.isNotEmpty) ...[
                  _sectionHeader('MESSAGES'),
                  ..._managersList.map((mgr) => _managerTile(mgr)).toList(),
                ],
                if (_systemMessages.isNotEmpty) ...[
                  if (_managersList.isNotEmpty) const SizedBox(height: 16),
                  _sectionHeader('SYSTEM NOTIFICATIONS'),
                  ..._systemMessages.map((msg) => _systemMessageTile(msg)).toList(),
                ],
              ],
            ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF7A8B99),
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _managerTile(dynamic mgr) {
    final name = mgr['name'] ?? 'User';
    final lastMsg = mgr['last_message'] ?? '';
    final time = _formatTime(mgr['last_message_time']);
    final unread = mgr['unread_count'] ?? 0;
    final managerId = mgr['user_id']?.toString() ?? '';
    final role = mgr['role']?.toString().toUpperCase() ?? 'MANAGER';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'M';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF394965).withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatThreadScreen(
                  renterId: _renterId,
                  senderId: managerId,
                  managerName: name,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFF394965).withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Color(0xFF394965),
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              color: Color(0xFF333D47),
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF394965).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              role == 'OWNER' ? 'Owner' : 'Manager',
                              style: const TextStyle(
                                color: Color(0xFF394965),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (mgr['property_title'] != null && mgr['property_title'].toString().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Property: ${mgr['property_title']}',
                          style: const TextStyle(
                            color: Color(0xFF394965),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        lastMsg.isEmpty ? 'Tap to start chatting' : lastMsg,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: lastMsg.isEmpty ? const Color(0xFFB0C4D4) : const Color(0xFF7A8B99),
                          fontSize: 13,
                          fontWeight: unread > 0 ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      time,
                      style: const TextStyle(
                        color: Color(0xFF7A8B99),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (unread > 0) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF394965),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _systemMessageTile(dynamic msg) {
    final title = msg['title'] ?? '';
    final message = msg['message'] ?? '';
    final type = msg['type'];
    final time = _formatTime(msg['created_at']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _getSystemIconColor(type).withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _getSystemIcon(type),
              color: _getSystemIconColor(type),
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Color(0xFF333D47),
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(
                        color: Color(0xFF7A8B99),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF7A8B99),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

