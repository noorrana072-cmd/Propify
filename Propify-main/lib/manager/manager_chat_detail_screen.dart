import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'package:propify/utils/time_utils.dart';

class ManagerChatDetailScreen extends StatefulWidget {
  final String otherUserId;
  final String otherUserName;
  final String managerId;
  final String otherUserRole;

  const ManagerChatDetailScreen({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    required this.managerId,
    required this.otherUserRole,
  });

  @override
  State<ManagerChatDetailScreen> createState() => _ManagerChatDetailScreenState();
}

class _ManagerChatDetailScreenState extends State<ManagerChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _getDisplayRole() {
    final role = widget.otherUserRole.toLowerCase();
    if (role.contains('renter')) return 'Renter';
    if (role.contains('owner')) return 'Owner';
    return 'Renter';
  }
  
  List<dynamic> _messages = [];
  bool _isLoading = true;
  Timer? _timer;
  StreamSubscription? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _loadCacheAndFetch();
    _markAsRead();

    // Auto-refresh on new chat notification or app resume
    _eventSubscription = AppEventBus().stream.listen((event) {
      if (event.type == 'chat' || event.type == 'resume') {
        _fetchMessages(silent: true);
        _markAsRead();
      }
    });

    // Auto-refresh every 5 seconds as fallback
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _fetchMessages(silent: true));
  }

  Future<void> _loadCacheAndFetch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'cache_manager_chat_thread_${widget.managerId}_${widget.otherUserId}';
      final cached = prefs.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        List decoded = jsonDecode(cached);
        if (mounted && decoded.isNotEmpty) {
          setState(() {
            _messages = decoded;
            _isLoading = false;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollController.hasClients) {
              _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
            }
          });
        }
      }
    } catch (_) {}
    _fetchMessages(silent: _messages.isNotEmpty);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _eventSubscription?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchMessages({bool silent = false}) async {
    if (!silent && _messages.isEmpty) setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.apiUrl}manager/chat/thread'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          'manager_id': widget.managerId,
          'owner_id': widget.otherUserId,
        }),
      );

      final data = jsonDecode(response.body);
      if (data['data'] != null) {
        final newMsgs = List.from(data['data'].reversed);
        final hasNewMessage = newMsgs.length > _messages.length;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('cache_manager_chat_thread_${widget.managerId}_${widget.otherUserId}', jsonEncode(newMsgs));
        } catch (_) {}
        if (mounted) {
          setState(() {
            _messages = newMsgs;
            _isLoading = false;
          });
        }
        // Auto-scroll to bottom only if initial load or new message arrived
        if (!silent || hasNewMessage) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollController.hasClients) {
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            }
          });
        }
      }
    } catch (e) {
      if (!silent && mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsRead() async {
    try {
      final res = await http.post(
        Uri.parse('${ApiConstants.apiUrl}manager/chat/read'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          'manager_id':    widget.managerId,
          'other_user_id': widget.otherUserId, // owner ya renter dono handle hoga
        }),
      );
      if (res.statusCode == 200) {
        AppEventBus().fire(AppEvent('notification'));
      }
    } catch (_) {}
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();

    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.apiUrl}manager/chat/send'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          'sender_id': widget.managerId,
          'receiver_id': widget.otherUserId,
          'message': text,
        }),
      );

      final data = jsonDecode(response.body);
      if (data['status'] == 'success') {
        _fetchMessages(silent: true);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to send message')),
      );
    }
  }

  bool _showDateSeparator(int index) {
    if (index == 0) return true;
    try {
      final prevDate = AppTimeUtils.parseServerDateTime(_messages[index - 1]['created_at']);
      final currDate = AppTimeUtils.parseServerDateTime(_messages[index]['created_at']);
      return prevDate.year != currDate.year || prevDate.month != currDate.month || prevDate.day != currDate.day;
    } catch (_) {
      return false;
    }
  }

  String _formatDateSeparator(String? raw) {
    if (raw == null) return '';
    try {
      final dt = AppTimeUtils.parseServerDateTime(raw);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final msgDay = DateTime(dt.year, dt.month, dt.day);
      final diff = today.difference(msgDay).inDays;

      if (diff == 0) return 'Today';
      if (diff == 1) return 'Yesterday';
      
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        automaticallyImplyLeading: false,
        iconTheme: const IconThemeData(color: Color(0xFF212E43)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE5EFF5)),
        ),
        title: Row(
          children: [
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF394965).withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF394965), size: 16),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF212E43),
              child: Text(
                widget.otherUserName.isNotEmpty ? widget.otherUserName[0].toUpperCase() : 'U',
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.otherUserName,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212E43),
                      fontFamily: 'Poppins',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFF2CA363),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "${_getDisplayRole()} • Active Now",
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF2CA363),
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.phone_outlined, color: Color(0xFF212E43)),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Calling feature coming soon')));
            },
          ),
          IconButton(
            icon: const Icon(Icons.videocam_outlined, color: Color(0xFF212E43)),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Video calling feature coming soon')));
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF394965)))
                : _messages.isEmpty
                    ? _buildEmptyChat()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isMine = msg['sender_id'].toString() == widget.managerId.toString() ||
                              msg['is_mine'] == true ||
                              msg['is_mine']?.toString() == 'true' ||
                              msg['is_mine'] == 1;
                          final showDateSep = _showDateSeparator(index);
                          return _buildMessageBubble(msg, isMine, showDateSep);
                        },
                      ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isMine, bool showDateSep) {
    return Column(
      children: [
        if (showDateSep)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE5EFF5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _formatDateSeparator(msg['created_at']),
              style: const TextStyle(
                color: Color(0xFF7A8899),
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        Align(
          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            decoration: BoxDecoration(
              gradient: isMine
                  ? const LinearGradient(
                      colors: [Color(0xFF394965), Color(0xFF212E43)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: isMine ? null : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: Radius.circular(isMine ? 20 : 4),
                bottomRight: Radius.circular(isMine ? 4 : 20),
              ),
              boxShadow: [
                BoxShadow(
                  color: isMine ? const Color(0xFF212E43).withOpacity(0.12) : Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
              border: isMine ? null : Border.all(color: const Color(0xFFE5EFF5), width: 1),
            ),
            child: Column(
              crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Text(
                  msg['message'] ?? '',
                  style: TextStyle(
                    color: isMine ? Colors.white : const Color(0xFF212E43),
                    fontSize: 14.5,
                    fontFamily: 'Poppins',
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatMsgTime(msg['created_at']),
                      style: TextStyle(
                        color: isMine ? Colors.white70 : const Color(0xFF7A8899),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (isMine) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.done_all_rounded,
                        color: Colors.white70,
                        size: 13,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatMsgTime(String? raw) {
    return AppTimeUtils.formatClockTime(raw);
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attachments coming soon')));
              },
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF394965).withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add_rounded, color: Color(0xFF394965), size: 20),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F9FA),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE5EFF5), width: 1),
                ),
                child: TextField(
                  controller: _messageController,
                  style: const TextStyle(color: Color(0xFF212E43), fontSize: 14, fontFamily: 'Poppins'),
                  decoration: InputDecoration(
                    hintText: 'Type a message...',
                    hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14, fontFamily: 'Poppins'),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF394965), Color(0xFF212E43)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF212E43),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChat() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF394965).withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 48,
                color: Color(0xFF394965),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No messages yet',
              style: TextStyle(
                color: Color(0xFF212E43),
                fontWeight: FontWeight.bold,
                fontSize: 18,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start a conversation with ${widget.otherUserName}. Ask a question or share an update.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF7A8899),
                fontSize: 13,
                fontFamily: 'Poppins',
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
