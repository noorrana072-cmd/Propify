import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'owner_app_bar_actions.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'package:propify/utils/time_utils.dart';

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  Message Model (Updated with isRead)
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class ChatMessage {
  final String id;
  String text;
  final bool isMine;
  final String time;
  final String fullDateTime;
  bool isEdited;
  bool isDeleted;
  bool isRead; // New field for blue ticks logic
  String? replyToText;
  String? replyToSender;
  String? reaction;
  final bool isVoice;
  final int voiceDurationSecs;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isMine,
    required this.time,
    required this.fullDateTime,
    this.isEdited = false,
    this.isDeleted = false,
    this.isRead = false, // Default is false (grey ticks)
    this.replyToText,
    this.replyToSender,
    this.reaction,
    this.isVoice = false,
    this.voiceDurationSecs = 0,
  });
}

class OwnerChatDetailScreen extends StatefulWidget {
  final String managerId;
  final String managerName;
  final String ownerId;

  const OwnerChatDetailScreen({
    super.key,
    required this.managerId,
    required this.managerName,
    required this.ownerId,
  });

  @override
  State<OwnerChatDetailScreen> createState() => _OwnerChatDetailScreenState();
}

class _OwnerChatDetailScreenState extends State<OwnerChatDetailScreen>
    with TickerProviderStateMixin {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  List<ChatMessage> _messages = [];
  bool _loading = true;
  bool _isSending = false;
  String _ownerId = "";
  Timer? _refreshTimer;

  ChatMessage? _editingMessage;
  ChatMessage? _replyingTo;

  bool _isRecording = false;
  int _recordSecs = 0;
  Timer? _recordTimer;
  StreamSubscription? _eventSubscription;

  final Set<String> _selected = {};
  bool get _isSelecting => _selected.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _initAndLoad();
    _msgController.addListener(_onTyping);

    _refreshTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      _loadMessages(silent: true);
      _markMessagesRead();
    });

    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted && (event.type == 'chat' || event.type == 'resume')) {
        _loadMessages(silent: true);
        _markMessagesRead();
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _recordTimer?.cancel();
    _eventSubscription?.cancel();
    _msgController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTyping() => setState(() {});

  Future<void> _initAndLoad() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    _ownerId = (prefs.get('user_id') ?? widget.ownerId).toString();
    await _loadCache();
    await _markMessagesRead();
    await _loadMessages(silent: _messages.isNotEmpty);
  }

  Future<void> _loadCache() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final cacheKey = 'cache_owner_chat_thread_${_ownerId}_${widget.managerId}';
      final cached = prefs.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        List decoded = jsonDecode(cached);
        if (mounted && decoded.isNotEmpty) {
          setState(() {
            _messages = decoded.map((msg) {
              return ChatMessage(
                id: msg['id']?.toString() ?? UniqueKey().toString(),
                text: msg['message'] ?? msg['text'] ?? '',
                isMine: msg['sender_id']?.toString() == _ownerId.toString() ||
                    msg['is_mine'] == true ||
                    msg['is_mine'] == 1 ||
                    msg['is_mine'] == "1",
                time: _formatTime(msg['created_at'] ?? msg['time']),
                fullDateTime: msg['created_at'] ?? msg['fullDateTime'] ?? '',
                isEdited: msg['is_edited'] == true || msg['is_edited'] == 1,
                isRead: msg['is_read'] == 1 || msg['is_read'] == true || msg['is_read'] == "1",
              );
            }).toList();
            _loading = false;
          });
          _scrollToBottom(animated: false);
        }
      }
    } catch (_) {}
  }

  Future<void> _markMessagesRead() async {
    try {
      final res = await Dio().post(
        "${ApiConstants.apiUrl}messages_mark_read",
        data: {"owner_id": _ownerId, "sender_id": widget.managerId},
        options: Options(headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
        }),
      );
      if (res.statusCode == 200) {
        AppEventBus().fire(AppEvent('notification'));
      }
    } catch (_) {}
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        if (animated) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          _scrollController.jumpTo(
            _scrollController.position.maxScrollExtent,
          );
        }
      }
    });
  }

  Future<void> _loadMessages({bool silent = false}) async {
    if (!silent && _messages.isEmpty) setState(() => _loading = true);
    try {
      var response = await Dio().get(
        "${ApiConstants.apiUrl}load_messages",
        queryParameters: {
          "owner_id": _ownerId,
          "sender_id": widget.managerId,
        },
      );

      if (response.statusCode == 200 && response.data["data"] != null) {
        List data = response.data["data"];
        data.sort((a, b) => DateTime.parse(a["created_at"])
            .compareTo(DateTime.parse(b["created_at"])));

        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('cache_owner_chat_thread_${_ownerId}_${widget.managerId}', jsonEncode(data));
        } catch (_) {}

        final hasNewMessage = data.length > _messages.length;
        if (mounted) {
          setState(() {
            _messages = data.map((msg) {
              return ChatMessage(
                id: msg['id']?.toString() ?? UniqueKey().toString(),
                text: msg['message'] ?? '',
                isMine: msg['sender_id']?.toString() == _ownerId.toString() ||
                    msg['is_mine'] == true ||
                    msg['is_mine'] == 1 ||
                    msg['is_mine'] == "1",
                time: _formatTime(msg['created_at']),
                fullDateTime: msg['created_at'] ?? '',
                isEdited: msg['is_edited'] == true || msg['is_edited'] == 1,
                isRead: msg['is_read'] == 1 || msg['is_read'] == true || msg['is_read'] == "1",
              );
            }).toList();
            _loading = false;
          });
        }
        if (!silent || hasNewMessage) {
          _scrollToBottom(animated: !silent);
        }
      }
    } catch (e) {
      debugPrint("Load messages error: $e");
    }
    if (!silent && mounted) setState(() => _loading = false);
  }

  Future<void> _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty || _isSending) return;

    if (_editingMessage != null) {
      setState(() {
        _editingMessage!.text = text;
        _editingMessage!.isEdited = true;
        _editingMessage = null;
      });
      _msgController.clear();
      FocusScope.of(context).unfocus();
      return;
    }

    final tempId = UniqueKey().toString();
    final replyText = _replyingTo?.text;
    final replySender = _replyingTo != null
        ? (_replyingTo!.isMine ? 'You' : widget.managerName)
        : null;

    final tempMsg = ChatMessage(
      id: tempId,
      text: text,
      isMine: true,
      isRead: false, // Naya message hamesha grey ticks se start hoga
      time: _timeNow(),
      fullDateTime: DateTime.now().toIso8601String(),
      replyToText: replyText,
      replyToSender: replySender,
    );

    setState(() {
      _messages.add(tempMsg);
      _replyingTo = null;
      _isSending = true;
    });

    _msgController.clear();
    _scrollToBottom();

    try {
      final response = await Dio().post(
        "${ApiConstants.apiUrl}messages_send",
        data: {
          "sender_id": _ownerId,
          "receiver_id": widget.managerId,
          "message": text,
        },
        options: Options(headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
        }),
      );

      if (response.statusCode == 200 &&
          response.data["status"] == "success") {
        // Automatically fetch fresh messages from the server to get the real ID and timestamp
        _loadMessages(silent: true);
      } else {
        _handleSendFailure(tempId);
      }
    } catch (e) {
      debugPrint("Send message error: $e");
      _handleSendFailure(tempId);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _handleSendFailure(String tempId) {
    if (!mounted) return;
    setState(() => _messages.removeWhere((m) => m.id == tempId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Failed to send message. Please try again.'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 2),
      ),
    );
  }

  String _formatTime(String? dateStr) {
    return AppTimeUtils.formatClockTime(dateStr);
  }

  String _timeNow() => _formatTime(DateTime.now().toIso8601String());

  String _dateLabel(String iso) {
    try {
      final dt = AppTimeUtils.parseServerDateTime(iso);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final msgDay = DateTime(dt.year, dt.month, dt.day);
      final diff = today.difference(msgDay).inDays;
      if (diff == 0) return 'Today';
      if (diff == 1) return 'Yesterday';
      const months = [
        '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${dt.day} ${months[dt.month]} ${dt.year}';
    } catch (_) {
      return '';
    }
  }

  bool _showDateSeparator(int index) {
    if (index == 0) return true;
    final prev = DateTime.tryParse(_messages[index - 1].fullDateTime);
    final curr = DateTime.tryParse(_messages[index].fullDateTime);
    if (prev == null || curr == null) return false;
    return prev.day != curr.day ||
        prev.month != curr.month ||
        prev.year != curr.year;
  }

  void _startRecording() {
    HapticFeedback.mediumImpact();
    setState(() {
      _isRecording = true;
      _recordSecs = 0;
    });
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _recordSecs++);
    });
  }

  void _stopRecording({bool send = true}) {
    _recordTimer?.cancel();
    if (!mounted) return;
    final secs = _recordSecs;
    setState(() {
      _isRecording = false;
      _recordSecs = 0;
    });
    if (send && secs > 0) {
      final msg = ChatMessage(
        id: UniqueKey().toString(),
        text: '',
        isMine: true,
        isRead: false,
        time: _timeNow(),
        fullDateTime: DateTime.now().toIso8601String(),
        isVoice: true,
        voiceDurationSecs: secs,
      );
      setState(() => _messages.add(msg));
      _scrollToBottom();
    }
  }

  String _fmtDuration(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _onLongPress(ChatMessage msg) {
    HapticFeedback.mediumImpact();
    if (_isSelecting) {
      _toggleSelect(msg.id);
      return;
    }
    _showMessageOptions(msg);
  }

  void _toggleSelect(String id) {
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  void _showMessageOptions(ChatMessage msg) {
    int optionCount = 4;
    if (msg.isMine && !msg.isVoice && !msg.isDeleted) optionCount++;
    if (msg.isMine && !msg.isDeleted) optionCount++;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.42 + (optionCount * 0.01).clamp(0.0, 0.2),
        minChildSize: 0.3,
        maxChildSize: 0.85,
        expand: false,
        builder: (context, sheetScrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      vertical: 10, horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: ['â¤ï¸', 'ðŸ˜‚', 'ðŸ˜®', 'ðŸ˜¢', 'ðŸ‘', 'ðŸ™']
                        .map(
                          (e) => GestureDetector(
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => msg.reaction = e);
                            },
                            child: Text(e,
                                style: const TextStyle(fontSize: 28)),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView(
                    controller: sheetScrollController,
                    shrinkWrap: true,
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(context).padding.bottom + 8,
                    ),
                    children: [
                      _optionTile(Icons.reply, 'Reply', Colors.blue, () {
                        Navigator.pop(context);
                        setState(() => _replyingTo = msg);
                        _focusNode.requestFocus();
                        Future.delayed(
                            const Duration(milliseconds: 300),
                            _scrollToBottom);
                      }),
                      _optionTile(
                          Icons.copy, 'Copy', Colors.grey[700]!, () {
                        Navigator.pop(context);
                        Clipboard.setData(ClipboardData(text: msg.text));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied to clipboard'),
                            duration: Duration(seconds: 1),
                            backgroundColor: Color(0xFF212E43),
                          ),
                        );
                      }),
                      if (msg.isMine && !msg.isVoice && !msg.isDeleted)
                        _optionTile(
                            Icons.edit_outlined, 'Edit', Colors.orange,
                            () {
                          Navigator.pop(context);
                          setState(() => _editingMessage = msg);
                          _msgController.text = msg.text;
                          _msgController.selection =
                              TextSelection.fromPosition(
                            TextPosition(offset: msg.text.length),
                          );
                          _focusNode.requestFocus();
                          Future.delayed(
                              const Duration(milliseconds: 300),
                              _scrollToBottom);
                        }),
                      _optionTile(
                          Icons.forward, 'Forward', Colors.green, () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Forward coming soon'),
                              duration: Duration(seconds: 1)),
                        );
                      }),
                      _optionTile(
                          Icons.check_circle_outline,
                          'Select',
                          Colors.purple, () {
                        Navigator.pop(context);
                        _toggleSelect(msg.id);
                      }),
                      if (msg.isMine && !msg.isDeleted)
                        _optionTile(
                            Icons.delete_outline, 'Delete', Colors.red,
                            () {
                          Navigator.pop(context);
                          _showDeleteDialog(msg);
                        }),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _optionTile(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(
        label,
        style: TextStyle(
          color: color == Colors.grey[700] ? Colors.black87 : color,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }

  void _showDeleteDialog(ChatMessage msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Message'),
        content: const Text('Delete this message for everyone?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                msg.isDeleted = true;
                msg.text = 'This message was deleted';
              });
            },
            child:
                const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3F9),
      resizeToAvoidBottomInset: true,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(child: _buildMessageList()),
          if (_replyingTo != null) _buildReplyPreview(),
          if (_editingMessage != null) _buildEditPreview(),
          _isRecording ? _buildRecordingBar() : _buildInputBar(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    if (_isSelecting) {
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
          icon: const Icon(Icons.close, color: Color(0xFF212E43)),
          onPressed: () => setState(() => _selected.clear()),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Color(0xFF394965),
                shape: BoxShape.circle,
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 8),
            Text('${_selected.length} selected', style: const TextStyle(color: Color(0xFF212E43), fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () {
              for (final id in _selected) {
                final msg = _messages.firstWhere(
                  (m) => m.id == id,
                  orElse: () => ChatMessage(
                      id: '',
                      text: '',
                      isMine: false,
                      time: '',
                      fullDateTime: ''),
                );
                if (msg.id.isNotEmpty && msg.isMine) {
                  msg.isDeleted = true;
                  msg.text = 'This message was deleted';
                }
              }
              setState(() => _selected.clear());
            },
          ),
          IconButton(
            icon: const Icon(Icons.forward, color: Color(0xFF212E43)),
            onPressed: () => setState(() => _selected.clear()),
          ),
        ],
      );
    }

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
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFF394965),
            child: Text(
              widget.managerName.isNotEmpty
                  ? widget.managerName[0].toUpperCase()
                  : 'M',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.managerName,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212E43),
                      fontFamily: 'Poppins'),
                  overflow: TextOverflow.ellipsis,
                ),
                const Text(
                  'Manager',
                  style: TextStyle(fontSize: 10, color: Color(0xFF7A8899), fontFamily: 'Poppins'),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [

        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Color(0xFF212E43)),
          color: Colors.white,
          onSelected: (val) {
            if (val == 'refresh') _loadMessages();
            if (val == 'clear') {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  title: const Text('Clear Chat'),
                  content: const Text('Clear all messages?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel')),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        setState(() => _messages.clear());
                      },
                      child: const Text('Clear',
                          style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'clear', child: Text('Clear Chat')),
          ],
        ),
      ],
    );
  }

  Widget _buildMessageList() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFF8B5CF6)));
    }
    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.chat_bubble_outline,
                size: 60, color: Colors.grey[400]),
            const SizedBox(height: 12),
            const Text('No messages yet',
                style: TextStyle(color: Colors.grey, fontSize: 15)),
            const SizedBox(height: 6),
            Text('Say hello to ${widget.managerName}!',
                style: TextStyle(color: Colors.grey[400], fontSize: 13)),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: _messages.length,
      itemBuilder: (_, i) {
        final msg = _messages[i];
        return Column(
          children: [
            if (_showDateSeparator(i)) _buildDateSeparator(msg.fullDateTime),
            GestureDetector(
              onLongPress: () => _onLongPress(msg),
              onTap: _isSelecting ? () => _toggleSelect(msg.id) : null,
              child: _buildBubble(msg),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDateSeparator(String iso) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.85),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 1))
          ],
        ),
        child: Text(
          _dateLabel(iso),
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ),
    );
  }

  // â”€â”€ Bubble with Blue Tick Logic â”€â”€
  Widget _buildBubble(ChatMessage msg) {
    final isMine = msg.isMine;
    final isSelected = _selected.contains(msg.id);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: EdgeInsets.only(
          top: 2,
          bottom: msg.reaction != null ? 18 : 4,
          left: isMine ? 60 : 0,
          right: isMine ? 0 : 60,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue.withOpacity(0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: msg.isDeleted
                    ? Colors.grey[200]
                    : isMine
                        ? const Color(0xFF212E43)
                        : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(14),
                  topRight: const Radius.circular(14),
                  bottomLeft: Radius.circular(isMine ? 14 : 3),
                  bottomRight: Radius.circular(isMine ? 3 : 14),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (msg.replyToText != null && !msg.isDeleted)
                    _buildReplyInsideBubble(
                        msg.replyToSender ?? '', msg.replyToText!),

                  if (msg.isVoice && !msg.isDeleted)
                    _buildVoiceBubbleContent(msg)
                  else
                    Text(
                      msg.isDeleted
                          ? 'ðŸš« This message was deleted'
                          : msg.text,
                      style: TextStyle(
                        fontSize: 14,
                        color: msg.isDeleted
                            ? Colors.grey
                            : isMine
                                ? Colors.white
                                : Colors.black87,
                        fontStyle: msg.isDeleted
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                    ),

                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (msg.isEdited && !msg.isDeleted)
                        const Text(' edited ',
                            style: TextStyle(
                                fontSize: 9,
                                color: Colors.grey,
                                fontStyle: FontStyle.italic)),
                      Text(msg.time,
                          style: TextStyle(
                              fontSize: 10,
                              color: isMine ? Colors.white70 : Colors.grey)),
                      if (isMine && !msg.isDeleted) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.done_all,
                          size: 14,
                          color: msg.isRead ? Colors.cyanAccent : Colors.white38,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            if (msg.reaction != null)
              Positioned(
                bottom: -14,
                right: isMine ? 8 : null,
                left: isMine ? null : 8,
                child: GestureDetector(
                  onTap: () => setState(() => msg.reaction = null),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.grey.shade300, width: 0.8),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 4)
                      ],
                    ),
                    child: Text(msg.reaction!,
                        style: const TextStyle(fontSize: 13)),
                  ),
                ),
              ),

            if (isSelected)
              Positioned(
                right: isMine ? -2 : null,
                left: isMine ? null : -2,
                top: 4,
                child: const CircleAvatar(
                  radius: 10,
                  backgroundColor: Color(0xFF394965),
                  child:
                      Icon(Icons.check, size: 13, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReplyInsideBubble(String sender, String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.06),
        borderRadius: BorderRadius.circular(8),
        border: const Border(
          left: BorderSide(color: Color(0xFF394965), width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(sender,
              style: const TextStyle(
                  color: Color(0xFF394965),
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _buildVoiceBubbleContent(ChatMessage msg) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircleAvatar(
          radius: 18,
          backgroundColor: Color(0xFF394965),
          child: Icon(Icons.play_arrow, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 8),
        Row(
          children: List.generate(
            18,
            (i) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 1),
              width: 3,
              height: (i % 3 == 0
                  ? 20.0
                  : i % 2 == 0
                      ? 14.0
                      : 10.0),
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _fmtDuration(msg.voiceDurationSecs),
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildReplyPreview() {
    final sender = _replyingTo!.isMine ? 'You' : widget.managerName;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          const Icon(Icons.reply, color: Color(0xFF394965), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sender,
                    style: const TextStyle(
                        color: Color(0xFF394965),
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
                Text(
                  _replyingTo!.isVoice
                      ? 'ðŸŽ¤ Voice message'
                      : _replyingTo!.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => setState(() => _replyingTo = null),
          ),
        ],
      ),
    );
  }

  Widget _buildEditPreview() {
    return Container(
      color: Colors.amber[50],
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          const Icon(Icons.edit, color: Colors.orange, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Editing message',
                    style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
                Text(_editingMessage!.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () {
              setState(() => _editingMessage = null);
              _msgController.clear();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    final hasText = _msgController.text.trim().isNotEmpty;
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 4,
                        offset: const Offset(0, 1))
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.emoji_emotions_outlined,
                          color: Colors.grey, size: 22),
                      onPressed: () {},
                    ),
                    Expanded(
                      child: TextField(
                        controller: _msgController,
                        focusNode: _focusNode,
                        maxLines: null,
                        minLines: 1,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Message',
                          hintStyle: TextStyle(
                              color: Colors.grey, fontSize: 14),
                          border: InputBorder.none,
                          contentPadding:
                              EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.attach_file,
                          color: Colors.grey, size: 22),
                      onPressed: _showAttachmentSheet,
                    ),
                    IconButton(
                      icon: const Icon(Icons.camera_alt_outlined,
                          color: Colors.grey, size: 22),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),

            GestureDetector(
              onTap: hasText ? _sendMessage : null,
              onLongPressStart:
                  !hasText ? (_) => _startRecording() : null,
              onLongPressEnd:
                  !hasText ? (_) => _stopRecording(send: true) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _isSending
                      ? const Color(0xFF212E43).withOpacity(0.6)
                      : const Color(0xFF212E43),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 6,
                        offset: const Offset(0, 2))
                  ],
                ),
                child: _isSending
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        hasText ? Icons.send_rounded : Icons.mic,
                        color: Colors.white,
                        size: 22,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordingBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Row(
          children: [
            GestureDetector(
              onTap: () => _stopRecording(send: false),
              child: const Icon(Icons.delete_outline,
                  color: Colors.red, size: 26),
            ),
            const SizedBox(width: 12),
            _pulsingDot(),
            const SizedBox(width: 8),
            const Text('Recording...',
                style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w500,
                    fontSize: 14)),
            const Spacer(),
            Text(
              _fmtDuration(_recordSecs),
              style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                  fontWeight: FontWeight.w500),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => _stopRecording(send: true),
              child: Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: Color(0xFF212E43),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 22),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pulsingDot() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1.0),
      duration: const Duration(milliseconds: 600),
      builder: (_, val, child) => Opacity(opacity: val, child: child),
      child: Container(
        width: 10,
        height: 10,
        decoration: const BoxDecoration(
            color: Colors.red, shape: BoxShape.circle),
      ),
    );
  }

  void _showAttachmentSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2)),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _attachOption(
                      Icons.insert_drive_file, 'Document', Colors.indigo),
                  _attachOption(
                      Icons.photo_library, 'Gallery', Colors.purple),
                  _attachOption(Icons.camera_alt, 'Camera', Colors.red),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _attachOption(Icons.headphones, 'Audio', Colors.orange),
                  _attachOption(
                      Icons.location_on, 'Location', Colors.green),
                  _attachOption(Icons.person, 'Contact', Colors.brown),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachOption(IconData icon, String label, Color color) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('$label coming soon'),
              duration: const Duration(seconds: 1),
              backgroundColor: const Color(0xFF212E43)),
        );
      },
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color.withOpacity(0.12),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: Colors.black87)),
        ],
      ),
    );
  }


}



