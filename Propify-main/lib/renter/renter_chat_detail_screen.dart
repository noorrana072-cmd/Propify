import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'package:propify/utils/time_utils.dart';

class RenterChatDetailScreen extends StatefulWidget {
  final String managerId;
  final String managerName;
  final String renterId;

  const RenterChatDetailScreen({
    super.key,
    required this.managerId,
    required this.managerName,
    required this.renterId,
  });

  @override
  State<RenterChatDetailScreen> createState() => _RenterChatDetailScreenState();
}

class _RenterChatDetailScreenState extends State<RenterChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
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
      final cacheKey = 'cache_renter_chat_detail_${widget.renterId}_${widget.managerId}';
      final cached = prefs.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        List decoded = jsonDecode(cached);
        if (mounted && decoded.isNotEmpty) {
          setState(() {
            _messages = decoded;
            _isLoading = false;
          });
          Future.delayed(const Duration(milliseconds: 300), () {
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
      final response = await http.get(
        Uri.parse('${ApiConstants.apiUrl}renter_chat_thread?renter_id=${widget.renterId}&sender_id=${widget.managerId}'),
      );

      final data = jsonDecode(response.body);
      if (data['data'] != null) {
        final newMsgs = List.from(data['data']);
        final hasNewMessage = newMsgs.length > _messages.length;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('cache_renter_chat_detail_${widget.renterId}_${widget.managerId}', jsonEncode(newMsgs));
        } catch (_) {}
        if (mounted) {
          setState(() {
            _messages = newMsgs;
            _isLoading = false;
          });
        }
        if (!silent || hasNewMessage) {
           Future.delayed(const Duration(milliseconds: 100), () {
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
      if (!silent) setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsRead() async {
    try {
      final res = await http.post(
        Uri.parse('${ApiConstants.apiUrl}renter_mark_read'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          'renter_id': widget.renterId,
          'sender_id': widget.managerId,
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
        Uri.parse('${ApiConstants.apiUrl}renter_send_message'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          'renter_id': widget.renterId,
          'receiver_id': widget.managerId,
          'message': text,
        }),
      );

      final data = jsonDecode(response.body);
      if (data['message'] == 'Message sent successfully') {
        _fetchMessages(silent: true);
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to send message')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF394965),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFF394965).withOpacity(0.12),
              child: Text(
                widget.managerName[0].toUpperCase(),
                style: const TextStyle(color: Color(0xFF394965), fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.managerName, style: const TextStyle(fontSize: 16, color: Color(0xFF333D47), fontWeight: FontWeight.w700)),
                  const Text('Manager', style: TextStyle(fontSize: 11, color: Color(0xFF394965), fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF394965).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF394965).withOpacity(0.3), width: 1),
                ),
                child: const Text(
                  "Renter",
                  style: TextStyle(
                    color: Color(0xFF394965),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ),
          ),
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
                          final isMine = msg['sender_id'].toString() == widget.renterId.toString() || msg['is_mine'] == true || msg['is_mine']?.toString() == 'true' || msg['is_mine'] == 1;
                          return _buildMessageBubble(msg, isMine);
                        },
                      ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isMine) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isMine ? const Color(0xFF394965) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              msg['message'] ?? '',
              style: TextStyle(
                color: isMine ? Colors.white : const Color(0xFF333D47),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatMsgTime(msg['created_at']),
              style: TextStyle(
                color: isMine ? Colors.white70 : const Color(0xFF7A8B99),
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatMsgTime(String? raw) {
    return AppTimeUtils.formatClockTime(raw);
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(10),
      color: Colors.white,
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                style: const TextStyle(color: Color(0xFF333D47)),
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: const TextStyle(color: Color(0xFF7A8B99)),
                  filled: true,
                  fillColor: const Color(0xFFF6F8F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: const Color(0xFF394965),
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                onPressed: _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChat() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.chat_bubble_outline, size: 64, color: Color(0xFF7A8B99)),
          const SizedBox(height: 16),
          Text(
            'Start a conversation with ${widget.managerName}',
            style: const TextStyle(color: Color(0xFF7A8B99), fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

