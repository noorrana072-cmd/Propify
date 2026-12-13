import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'package:propify/utils/time_utils.dart';

// â”€â”€â”€ Theme Colors (matches Renter AppColors) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const _kNavy      = Color(0xFF212E43);
const _kCyan      = Color(0xFF394965);
const _kAqua      = Color(0xFF394965);
const _kSky       = Color(0xFF7A8899);
const _kBg        = Color(0xFFF4F9FA);
const _kCard      = Color(0xFFFFFFFF);
const _kDivider   = Color(0xFFE5EFF5);
const _kTextHead  = Color(0xFF212E43);
const _kTextMuted = Color(0xFF7A8899);
const _kSuccess   = Color(0xFF2CA363);
const _kWarning   = Color(0xFFF15A4A);


// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// USAGE (kisi bhi screen se call karo):
//
//   Navigator.push(context, MaterialPageRoute(
//     builder: (_) => NotificationScreen(role: 'manager'),  // ya 'owner' ya 'vendor'
//   ));
//
// Badge ke liye unread count:
//   NotificationBadge(role: 'manager', userId: '5')
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class NotificationScreen extends StatefulWidget {
  final String role; // 'manager' | 'owner' | 'vendor'

  const NotificationScreen({super.key, required this.role});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<_Notif> _all = [];
  bool _loading = true;
  bool _markingAll = false;
  String? _userId;
  Timer? _pollTimer;
  StreamSubscription? _eventSubscription;

  // API base â€” role ke hisaab se
  String get _base => '${ApiConstants.apiUrl}${widget.role}/notifications';

  @override
  void initState() {
    super.initState();
    _init();
    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _fetchAll(silent: true);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _eventSubscription?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('user_id') ?? prefs.getInt('user_id')?.toString();
    debugPrint('=== NOTIF LOADED USER ID: $_userId ===');
    await _fetchAll();
    
    // Auto-mark as read when screen is opened/seen
    if (_all.any((n) => !n.isRead)) {
      await _markAllRead(showFeedback: false);
    }

    // Live polling — har 15 second mein
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchAll(silent: true);
    });
  }

  // —— 1. LIST fetch ——————————————————————————————————————————————————————
  Future<void> _fetchAll({bool silent = false}) async {
    if (_userId == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    if (!silent && mounted) setState(() => _loading = true);

    debugPrint('=== NOTIF URL: $_base?user_id=$_userId ===');
    debugPrint('=== NOTIF USER ID: $_userId ===');

    try {
      final res = await http.get(
        Uri.parse('$_base?user_id=$_userId'),
      );

      debugPrint('=== NOTIF STATUS: ${res.statusCode} ===');
      debugPrint('=== NOTIF BODY: ${res.body} ===');

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        
        // Handle different possible JSON structures
        List items = [];
        if (body is List) {
          items = body;
        } else if (body['data'] is List) {
          items = body['data'];
        } else if (body['notifications'] is List) {
          items = body['notifications'];
        }

        if (mounted) {
          setState(() {
            _all = items.map((e) => _Notif.fromJson(e)).toList();
            _loading = false;
          });
        }
      } else {
        if (mounted) setState(() => _loading = false);
      }
    } catch (e) {
      debugPrint('=== NOTIF ERROR: $e ===');
      if (mounted) setState(() => _loading = false);
    }
  }

  // ——— 2. MARK ALL READ ——————————————————————————————————————————————————————
  Future<void> _markAllRead({bool showFeedback = true}) async {
    if (_userId == null || _markingAll) return;
    if (mounted) setState(() => _markingAll = true);

    debugPrint('=== MARK ALL READ URL: $_base/read ===');
    debugPrint('=== MARK ALL READ USER ID: $_userId ===');
    try {
      final res = await http.post(
        Uri.parse('$_base/read'),
        body: {'user_id': _userId},
      );
      debugPrint('=== MARK ALL READ STATUS: ${res.statusCode} ===');

      if (res.statusCode == 200) {
        if (mounted) {
          setState(() {
            for (var n in _all) n.isRead = true;
          });
        }
        // Badge update karo
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setInt('unread_notifications', 0);
        AppEventBus().fire(AppEvent('notification'));
        if (showFeedback) {
          _snack('All notifications marked as read', Colors.green);
        }
      } else {
        if (showFeedback) {
          _snack('Something went wrong, please try again', Colors.red);
        }
      }
    } catch (_) {
      if (showFeedback) {
        _snack('Network error', Colors.red);
      }
    }

    if (mounted) setState(() => _markingAll = false);
  }

  // â”€â”€ 3. MARK ONE READ (tap par) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _markOneRead(_Notif n) async {
    if (n.isRead || _userId == null) return;
    setState(() => n.isRead = true);

    try {
      final res = await http.post(
        Uri.parse('$_base/read'),
        body: {
          'user_id': _userId,
          'notification_ids[]': n.id.toString(),
        },
      );
      if (res.statusCode == 200) {
        AppEventBus().fire(AppEvent('notification'));
      }
    } catch (_) {}
  }

  // â”€â”€ 4. DELETE (swipe) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _delete(_Notif n) async {
    setState(() => _all.remove(n));

    final res = await http.post(
      Uri.parse('$_base/delete'),
      body: {
        'user_id': _userId,
        'notification_id': n.id.toString(),
      },
    );

    if (res.statusCode != 200) {
      // Agar delete fail â€” wapas add kar do
      setState(() => _all.insert(0, n));
      _snack('Failed to delete, please try again', Colors.red);
    } else {
      AppEventBus().fire(AppEvent('notification'));
    }
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color, duration: const Duration(seconds: 2)),
    );
  }

  // â”€â”€ Helpers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  bool get _hasUnread => _all.any((n) => !n.isRead);

  List<_Notif> get _today =>
      _all.where((n) => DateTime.now().difference(n.createdAt).inHours < 24).toList();

  List<_Notif> get _thisWeek {
    return _all.where((n) {
      final d = DateTime.now().difference(n.createdAt);
      return d.inHours >= 24 && d.inDays < 7;
    }).toList();
  }

  List<_Notif> get _older =>
      _all.where((n) => DateTime.now().difference(n.createdAt).inDays >= 7).toList();

  String _timeAgo(DateTime t) {
    return AppTimeUtils.formatTimeAgo(t);
  }

  Color get _themeColor {
    return _kCyan;
  }

  IconData _typeIcon(String type) {
    if (type.contains('maintenance') || type.contains('job')) return Icons.build;
    if (type.contains('rent') || type.contains('payment')) return Icons.receipt_long;
    if (type.contains('application')) return Icons.assignment;
    if (type.contains('resolved')) return Icons.check_circle;
    if (type.contains('chat') || type.contains('message')) return Icons.chat;
    return Icons.notifications;
  }

  Color _typeColor(String type) {
    if (type.contains('resolved') || type.contains('completed') || type.contains('accepted')) {
      return _kSuccess;
    }
    if (type.contains('declined') || type.contains('rejected')) return Colors.red;
    if (type.contains('payment') || type.contains('rent')) return _kWarning;
    if (type.contains('application')) return _kNavy;
    return _kSky;
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'renter': return const Color(0xFF047857);
      case 'vendor': return const Color(0xFF00ACC1);
      case 'owner': return const Color(0xFF71717A);
      case 'manager':
      default: return const Color(0xFF394965);
    }
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  // â”€â”€ BUILD â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF212E43), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Color(0xFF394965),
                shape: BoxShape.circle,
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                'Notifications',
                style: const TextStyle(
                  color: Color(0xFF212E43),
                  fontWeight: FontWeight.bold,
                  fontSize: 16.0,
                  fontFamily: 'Poppins',
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _getRoleColor(widget.role).withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _getRoleColor(widget.role).withOpacity(0.3), width: 0.8),
              ),
              child: Text(
                _capitalize(widget.role),
                style: TextStyle(
                  color: _getRoleColor(widget.role),
                  fontSize: 8.0,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
        actions: [
          if (_markingAll)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2CA363)),
              ),
            )
          else
            IconButton(
              icon: Icon(
                Icons.done_all_rounded,
                color: _hasUnread ? const Color(0xFF394965) : Colors.grey.shade400,
                size: 22,
              ),
              onPressed: _hasUnread ? _markAllRead : null,
              tooltip: 'Mark all read',
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: _themeColor))
          : _all.isEmpty
              ? _empty()
              : RefreshIndicator(
                  onRefresh: _fetchAll,
                  color: _themeColor,
                  child: ListView(
                    children: [
                      if (_today.isNotEmpty) ...[
                        _section('TODAY'),
                        ..._today.map(_tile),
                      ],
                      if (_thisWeek.isNotEmpty) ...[
                        _section('THIS WEEK'),
                        ..._thisWeek.map(_tile),
                      ],
                      if (_older.isNotEmpty) ...[
                        _section('OLDER'),
                        ..._older.map(_tile),
                      ],
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
    );
  }

  // â”€â”€ Section header â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _section(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: _kNavy,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  // â”€â”€ Notification tile â€” swipe to delete â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _tile(_Notif n) {
    return Dismissible(
      key: Key(n.id.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        color: Colors.red.shade400,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => _delete(n),
      child: GestureDetector(
        onTap: () => _markOneRead(n),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: _kCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: n.isRead ? _kDivider : _kCyan.withOpacity(0.3),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Left colored bar â€” unread ke liye
              Container(
                width: 5,
                height: 80,
                decoration: BoxDecoration(
                  color: n.isRead ? Colors.transparent : _kCyan,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                ),
              ),

              // Icon circle
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: _typeColor(n.type).withOpacity(0.1),
                  child: Icon(
                    _typeIcon(n.type),
                    color: _typeColor(n.type),
                    size: 20,
                  ),
                ),
              ),

              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.title,
                        style: TextStyle(
                          fontWeight: n.isRead ? FontWeight.w500 : FontWeight.bold,
                          fontSize: 14,
                          color: n.isRead ? _kTextMuted : _kTextHead,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        n.message,
                        style: const TextStyle(fontSize: 12, color: _kTextMuted, height: 1.4),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _timeAgo(n.createdAt),
                        style: const TextStyle(fontSize: 11, color: _kSky),
                      ),
                    ],
                  ),
                ),
              ),

              if (!n.isRead)
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: _kCyan,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // â”€â”€ Empty state â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _empty() {
    return RefreshIndicator(
      onRefresh: _fetchAll,
      color: _themeColor,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.notifications_none_outlined, size: 80, color: _kDivider),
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
                  style: TextStyle(color: _kTextMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// BADGE WIDGET â€” AppBar ya bottom nav mein use karo
//
// Usage:
//   NotificationBadge(role: 'manager', child: Icon(Icons.notifications))
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class NotificationBadge extends StatefulWidget {
  final String role;
  final Widget child;
  final bool forChat;
  final String? badgeType;

  const NotificationBadge({
    super.key,
    required this.role,
    required this.child,
    this.forChat = false,
    this.badgeType,
  });

  @override
  State<NotificationBadge> createState() => _NotificationBadgeState();
}

class _NotificationBadgeState extends State<NotificationBadge> {
  int _count = 0;
  Timer? _timer;
  String? _userId;
  StreamSubscription? _eventSubscription;

  String get _url =>
      '${ApiConstants.apiUrl}${widget.role}/notifications/unread-count';

  @override
  void initState() {
    super.initState();
    _init();
    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _fetch();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _eventSubscription?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('user_id') ?? 
              prefs.getInt('user_id')?.toString() ??
              prefs.getString('vendor_id') ??
              prefs.getInt('vendor_id')?.toString() ??
              prefs.getString('owner_id') ??
              prefs.getInt('owner_id')?.toString();
    await _fetch();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _fetch());
  }

  Future<void> _fetch() async {
    if (_userId == null) return;
    try {
      final listUrl = '${ApiConstants.apiUrl}${widget.role}/notifications?user_id=$_userId';
      final res = await http.get(Uri.parse(listUrl));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body != null) {
          int unreadGeneral = int.tryParse(body['unread_count']?.toString() ?? '0') ?? 0;
          
          if (widget.forChat) {
            // Only count unread chat messages from the visible list
            final List data = body['data'] as List? ?? [];
            int unreadChat = 0;
            for (var n in data) {
              final type = (n['type'] ?? '').toString();
              final title = (n['title'] ?? '').toString();
              final isRead = n['is_read'] == 1 || n['is_read'] == true || n['is_read'] == '1';
              final isChatMsg = type == 'chat_message' || title.toLowerCase() == 'new message';

              if (!isRead && isChatMsg) {
                unreadChat++;
              }
            }
            if (mounted) setState(() => _count = unreadChat);
          } else if (widget.badgeType != null) {
            // Filter by specific notification type
            final List data = body['data'] as List? ?? [];
            int unreadSpecific = 0;
            for (var n in data) {
              final type = (n['type'] ?? '').toString().toLowerCase();
              final isRead = n['is_read'] == 1 || n['is_read'] == true || n['is_read'] == '1';
              
              if (!isRead && type.contains(widget.badgeType!.toLowerCase())) {
                unreadSpecific++;
              }
            }
            if (mounted) setState(() => _count = unreadSpecific);
          } else {
            // Use the absolute total unread count from the backend
            if (mounted) setState(() => _count = unreadGeneral);
          }
        }
      }
    } catch (e) {
      // ignore
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        if (_count > 0)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              child: Text(
                _count > 99 ? '99+' : '$_count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// MODEL
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _Notif {
  final int id;
  final String title;
  final String message;
  final String type;
  bool isRead;
  final DateTime createdAt;

  _Notif({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  factory _Notif.fromJson(Map<String, dynamic> j) {
    return _Notif(
      id: int.tryParse(j['id'].toString()) ?? 0,
      title: j['title'] ?? j['notification_title'] ?? 'Notification',
      message: j['message'] ?? j['notification_message'] ?? j['body'] ?? '',
      type: j['type'] ?? j['notification_type'] ?? '',
      isRead: j['is_read'] == true || 
              j['is_read'] == 1 || 
              j['is_read'].toString() == '1' ||
              j['read'] == true || 
              j['read'] == 1 ||
              j['read'].toString() == '1',
      createdAt: AppTimeUtils.parseServerDateTime(j['created_at'] ?? j['date']),
    );
  }
}


