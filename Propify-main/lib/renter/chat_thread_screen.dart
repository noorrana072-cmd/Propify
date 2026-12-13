import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'package:propify/utils/time_utils.dart';

class ChatThreadScreen extends StatefulWidget {
  final String renterId;
  final String senderId;
  final String managerName;

  const ChatThreadScreen({
    super.key,
    required this.renterId,
    required this.senderId,
    required this.managerName,
  });

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  bool _isLoading = true;
  bool _isSending = false;
  List<dynamic> _messages = [];
  String? _error;
  String? _replyToMessage;
  Timer? _pollingTimer;
  StreamSubscription? _eventSubscription;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadCacheAndFetch();
    _markMessagesAsRead();
    _startPolling();

    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted && (event.type == 'chat' || event.type == 'resume')) {
        _fetchMessages(initial: false);
        _markMessagesAsRead();
      }
    });
  }

  Future<void> _loadCacheAndFetch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'cache_renter_chat_thread_${widget.renterId}_${widget.senderId}';
      final cached = prefs.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        List decoded = jsonDecode(cached);
        if (mounted && decoded.isNotEmpty) {
          setState(() {
            _messages = decoded;
            _isLoading = false;
          });
          _scrollToBottom();
        }
      }
    } catch (_) {}
    _fetchMessages(initial: _messages.isEmpty);
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _eventSubscription?.cancel();
    _scrollController.dispose();
    _messageController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchMessages(initial: false);
    });
  }

  // ✅ FIX 1: Invalid date check added
  bool _isValidDate(String? dateStr) {
    if (dateStr == null) return false;
    if (dateStr.startsWith('0000')) return false;
    return true;
  }

  // API No.2 — Fetch Messages
  Future<void> _fetchMessages({bool initial = false}) async {
    try {
      if (initial && _messages.isEmpty) {
        setState(() {
          _error = null;
          _isLoading = true;
          _messages = [];
        });
      }

      final url =
          '${ApiConstants.apiUrl}renter_chat_thread'
          '?renter_id=${widget.renterId}&sender_id=${widget.senderId}';

      final response = await http.get(Uri.parse(url));
      final rawBody = response.body;

      if (response.statusCode == 200) {
        final data = jsonDecode(rawBody);

        List<dynamic> newMessages = [];

        if (data is List) {
          newMessages = data;
        } else if (data is Map) {
          if (data['messages'] != null && data['messages'] is List) {
            newMessages = data['messages'];
          } else if (data['data'] != null && data['data'] is List) {
            newMessages = data['data'];
          } else if (data['chats'] != null && data['chats'] is List) {
            newMessages = data['chats'];
          }
        }

        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('cache_renter_chat_thread_${widget.renterId}_${widget.senderId}', jsonEncode(newMessages));
        } catch (_) {}

        // ✅ FIX 2: Sirf tab scroll karo jab naya message aaye
        final hadNewMessages = newMessages.length > _messages.length;

        if (mounted) {
          setState(() {
            _messages = newMessages;
            _isLoading = false;
            _error = null;
          });
          if (hadNewMessages) _scrollToBottom();
        }
      } else {
        if (mounted) {
          setState(() {
            if (initial) {
              _error = 'Server error: ${response.statusCode}';
              _isLoading = false;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH ERROR: $e');
      if (mounted) {
        setState(() {
          if (initial) {
            _error = 'Error: $e';
            _isLoading = false;
          }
        });
      }
    }
  }

  // API No.4 â€” Mark as Read
  Future<void> _markMessagesAsRead() async {
    try {
      await http.post(
        Uri.parse(
          '${ApiConstants.apiUrl}renter_mark_read',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'renter_id': widget.renterId,
          'sender_id': widget.senderId,
        }),
      );
    } catch (_) {}
  }

  // API No.3 â€” Send Message
  // âœ… FIX 3: Send ke baad fresh fetch karo, manual add nahi
  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      final response = await http.post(
        Uri.parse(
          '${ApiConstants.apiUrl}renter_send_message',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'renter_id': widget.renterId,
          'receiver_id': widget.senderId,
          'message': text,
        }),
      );

      if (response.statusCode == 200) {
        _messageController.clear();
        setState(() {
          _isSending = false;
          _replyToMessage = null;
        });
        // âœ… Fresh fetch so message list is accurate
        await _fetchMessages(initial: false);
        _scrollToBottom();
      } else {
        setState(() => _isSending = false);
        _showSnackbar('Failed to send message', Colors.red);
      }
    } catch (e) {
      setState(() => _isSending = false);
      _showSnackbar('Error: $e', Colors.red);
    }
  }

  void _showSnackbar(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  void _scrollToBottom() {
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

  String _formatTime(String? dateTimeStr) {
    return AppTimeUtils.formatClockTime(dateTimeStr);
  }

  String _formatDateHeader(String? dateTimeStr) {
    if (!_isValidDate(dateTimeStr)) return '';
    try {
      final dt = AppTimeUtils.parseServerDateTime(dateTimeStr);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final msgDate = DateTime(dt.year, dt.month, dt.day);
      if (msgDate == today) return 'Today';
      if (msgDate == yesterday) return 'Yesterday';
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return '';
    }
  }

  bool _shouldShowDateHeader(int index) {
    if (index == 0) return true;
    final curr = _messages[index]['created_at'] ?? '';
    final prev = _messages[index - 1]['created_at'] ?? '';
    if (!_isValidDate(curr) || !_isValidDate(prev)) return false;
    try {
      final currDate = AppTimeUtils.parseServerDateTime(curr);
      final prevDate = AppTimeUtils.parseServerDateTime(prev);
      return !DateUtils.isSameDay(currDate, prevDate);
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F9),
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(child: _buildBody()),
          if (_replyToMessage != null) _buildReplyPreview(),
          _buildInputBar(),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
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
          CircleAvatar(
            radius: 17,
            backgroundColor: const Color(0xFF394965).withOpacity(0.12),
            child: Text(
              widget.managerName.isNotEmpty
                  ? widget.managerName[0].toUpperCase()
                  : 'M',
              style: const TextStyle(
                color: Color(0xFF394965),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.managerName,
                style: const TextStyle(
                  color: Color(0xFF212E43),
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
              const Text(
                'Property Manager',
                style: TextStyle(color: Color(0xFF394965), fontSize: 11, fontFamily: 'Poppins'),
              ),
            ],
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
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF394965)),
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
              onPressed: () => _fetchMessages(initial: true),
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: const Text('Retry', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF394965),
              ),
            ),
          ],
        ),
      );
    }

    if (_messages.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline, color: Color(0xFF7A8B99), size: 48),
            SizedBox(height: 12),
            Text(
              'No messages yet',
              style: TextStyle(color: Color(0xFF7A8B99), fontSize: 16, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 4),
            Text(
              'Start the conversation!',
              style: TextStyle(color: Color(0xFF7A8B99), fontSize: 13),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final msg = _messages[index];

        // âœ… FIX 1 (MAIN FIX): use sender_id directly as is_mine might be misparsed
        final isMe = msg['sender_id']?.toString() == widget.renterId.toString() || msg['is_mine'] == true || msg['is_mine']?.toString() == 'true' || msg['is_mine'] == 1;

        return Column(
          children: [
            if (_shouldShowDateHeader(index))
              _buildDateHeader(_formatDateHeader(msg['created_at'])),
            GestureDetector(
              onLongPress: () => _showMessageOptions(msg, isMe),
              onHorizontalDragEnd: (details) {
                if (details.primaryVelocity != null &&
                    details.primaryVelocity! > 200) {
                  setState(() => _replyToMessage = msg['message'] ?? '');
                  _focusNode.requestFocus();
                }
              },
              child: _messageBubble(msg, isMe),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDateHeader(String date) {
    if (date.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 4,
              ),
            ],
          ),
          child: Text(
            date,
            style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Widget _buildReplyPreview() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFDDE3E8))),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF394965),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Replying to',
                  style: TextStyle(
                    color: Color(0xFF394965),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _replyToMessage ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF7A8B99),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Color(0xFF7A8B99), size: 20),
            onPressed: () => setState(() => _replyToMessage = null),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFDDE3E8))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F8F9),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _messageController,
                focusNode: _focusNode,
                style: const TextStyle(color: Color(0xFF333D47)),
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: TextStyle(color: Color(0xFF7A8B99)),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: InputBorder.none,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _messageController.text.trim().isEmpty
                    ? const Color(0xFFD0D7DE)
                    : const Color(0xFF394965),
                shape: BoxShape.circle,
              ),
              child: _isSending
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(
                      _messageController.text.trim().isEmpty
                          ? Icons.mic
                          : Icons.send,
                      color: Colors.white,
                      size: 20,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMessageOptions(Map<String, dynamic> msg, bool isMe) {
    final text = msg['message'] ?? '';
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E2D3D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.reply, color: Color(0xFF6B8CA8)),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)
                ]
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 10),
            Text('Reply', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
              onTap: () {
                Navigator.pop(context);
                setState(() => _replyToMessage = text);
                _focusNode.requestFocus();
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy, color: Color(0xFF8A9BAE)),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)
                ]
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 10),
            Text('Copy', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
              onTap: () {
                Navigator.pop(context);
                _showSnackbar('Message copied!', const Color(0xFF6B8CA8));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _messageBubble(Map<String, dynamic> msg, bool isMe) {
    final text = msg['message'] ?? '';
    final time = _formatTime(msg['created_at']);
    final isRead = msg['is_read']?.toString() == '1';

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          top: 4,
          bottom: 4,
          left: isMe ? 48 : 0,
          right: isMe ? 0 : 48,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF394965) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 16),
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
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: TextStyle(
                color: isMe ? Colors.white : const Color(0xFF333D47),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            if (time.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    time,
                    style: TextStyle(
                      color: isMe ? Colors.white70 : const Color(0xFF7A8B99),
                      fontSize: 10,
                    ),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.done_all,
                      size: 14,
                      color: isRead ? Colors.white : Colors.white70,
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

