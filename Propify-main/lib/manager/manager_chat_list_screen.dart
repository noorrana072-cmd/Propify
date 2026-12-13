import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'manager_chat_detail_screen.dart';
import 'package:propify/api_constants.dart';
import 'package:lottie/lottie.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'package:propify/utils/time_utils.dart';

class ManagerChatListScreen extends StatefulWidget {
  final String managerId;
  const ManagerChatListScreen({super.key, required this.managerId});

  @override
  State<ManagerChatListScreen> createState() => _ManagerChatListScreenState();
}

class _ManagerChatListScreenState extends State<ManagerChatListScreen> {
  bool _isLoading = true;
  String _errorMsg = '';
  List<Map<String, dynamic>> _chatList = [];
  String _managerId = '';
  List<dynamic> _activeProperties = [];

  Timer? _timer;
  StreamSubscription? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _loadCacheAndFetch();

    // Silent background refresh every 15s - no spinner
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchChatList(silent: true);
    });

    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _fetchChatList(silent: true);
    });
  }

  Future<void> _loadCacheAndFetch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'cache_manager_chat_list_${widget.managerId}';
      final cached = prefs.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        List decoded = jsonDecode(cached);
        if (mounted && decoded.isNotEmpty) {
          setState(() {
            _chatList = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
            _isLoading = false;
          });
        }
      }
    } catch (_) {}
    _fetchChatList(silent: _chatList.isNotEmpty);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _eventSubscription?.cancel();
    super.dispose();
  }

  Future<void> _fetchChatList({bool silent = false}) async {
    if (!silent && _chatList.isEmpty) {
      setState(() {
        _isLoading = true;
        _errorMsg = '';
      });
    }

    try {
      _managerId = widget.managerId;

      // 1. Fetch active conversations
      final uri = Uri.parse('${ApiConstants.apiUrl}manager/chat/conversations');
      final response = await http.post(
        uri,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({'manager_id': _managerId}),
      );
      
      final data = jsonDecode(response.body);
      List<dynamic> activeChats = [];
      if (data['status'] == true) {
        List allChats = data['data'] ?? [];
        activeChats = allChats.where((chat) {
          bool isSelf = chat['user_id']?.toString() == _managerId;
          return !isSelf;
        }).toList();
      }

      // 2. Fetch assigned property owners
      List<dynamic> assignedOwners = [];
      try {
        final propUri = Uri.parse('${ApiConstants.apiUrl}assigned_properties?manager_id=$_managerId');
        final propRes = await http.get(propUri);
        if (propRes.statusCode == 200) {
          final pData = jsonDecode(propRes.body);
          if (pData['status'] == true) {
            _activeProperties = pData['active_properties'] ?? [];
            for (var prop in _activeProperties) {
              final oId = prop['owner_id']?.toString();
              final oName = prop['owner_name']?.toString() ?? 'Property Owner';
              
              if (oId != null && oId != 'null' && oId.isNotEmpty && oId != '0') {
                bool inActive = activeChats.any((c) => c['user_id']?.toString() == oId);
                if (!inActive) {
                  bool added = assignedOwners.any((c) => c['user_id']?.toString() == oId);
                  if (!added) {
                    assignedOwners.add({
                      'user_id': oId,
                      'name': oName,
                      'last_message': 'Tap to start conversation',
                      'last_message_time': '',
                      'unread_count': 0,
                      'photo': '', 
                      'role': 'owner',
                      'property_title': prop['title']?.toString() ?? ''
                    });
                  }
                }
              }
            }
          }
        }
      } catch (e) {
        debugPrint("Error fetching owners for manager: $e");
      }

      // 3. Combine and Sort
      final List<Map<String, dynamic>> combinedList = [
        ...activeChats.map((c) => Map<String, dynamic>.from(c as Map)),
        ...assignedOwners.map((c) => Map<String, dynamic>.from(c as Map))
      ];

      combinedList.sort((a, b) {
        final timeA = a['last_message_time']?.toString() ?? '';
        final timeB = b['last_message_time']?.toString() ?? '';
        if (timeA.isEmpty && timeB.isEmpty) return 0;
        if (timeA.isEmpty) return 1;
        if (timeB.isEmpty) return -1;
        try {
          return DateTime.parse(timeB).compareTo(DateTime.parse(timeA));
        } catch (_) {
          return 0;
        }
      });

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('cache_manager_chat_list_${widget.managerId}', jsonEncode(combinedList));
      } catch (_) {}

      setState(() {
        _chatList = combinedList;
        _isLoading = false;
        if (combinedList.isEmpty) {
          _errorMsg = '';
        }
      });
    } catch (e, stack) {
      debugPrint("Error loading chats: $e\n$stack");
      setState(() {
        _errorMsg = 'Error loading chats';
        _isLoading = false;
      });
    }
  }

  String _sanitizeRole(String userId, String name, String rawRole) {
    final cleanRole = rawRole.toLowerCase();

    if (cleanRole.contains('renter') && cleanRole.contains('owner')) {
      for (var prop in _activeProperties) {
        final oId = prop['owner_id']?.toString();
        if (oId != null && oId == userId) {
          return 'OWNER';
        }
      }

      for (var prop in _activeProperties) {
        final rName = prop['renter_name']?.toString().toLowerCase();
        if (rName != null && rName == name.toLowerCase()) {
          return 'RENTER';
        }
      }

      return 'RENTER';
    }

    if (cleanRole.contains('renter')) {
      return 'RENTER';
    }

    if (cleanRole.contains('owner')) {
      return 'OWNER';
    }

    return 'RENTER';
  }

  String _smartTime(String? raw) {
    return AppTimeUtils.formatChatDateOrTime(raw);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF394965)))
          : _errorMsg.isNotEmpty
              ? _buildErrorUI()
              : _chatList.isEmpty
                  ? _buildEmptyUI()
                  : RefreshIndicator(
                      color: const Color(0xFF394965),
                      onRefresh: _fetchChatList,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount: _chatList.length,
                        itemBuilder: (context, index) {
                          return _buildTile(_chatList[index]);
                        },
                      ),
                    ),
    );
  }

  Widget _buildTile(Map<String, dynamic> chat) {
    final name = (chat['name'] ?? 'User').toString();
    final rawRole = (chat['role'] ?? '').toString();
    final role = _sanitizeRole(chat['user_id']?.toString() ?? '', name, rawRole);
    final lastMsg = (chat['last_message'] ?? '').toString().trim();
    final rawTime = (chat['last_message_time'] ?? '').toString();
    final otherUserId = (chat['user_id'] ?? '').toString();
    final userPhoto = (chat['photo'] ?? '').toString();
    final unread = int.tryParse(chat['unread_count'].toString()) ?? 0;
    final propertyTitle = (chat['property_title'] ?? '').toString();

    final initials = name.isNotEmpty
        ? name.split(' ').map((e) => e[0]).take(2).join().toUpperCase()
        : 'U';

    final timeStr = _smartTime(rawTime);
    final isUnread = unread > 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(
          color: isUnread ? const Color(0xFF394965).withOpacity(0.2) : const Color(0xFFE5EFF5),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ManagerChatDetailScreen(
                  otherUserId: otherUserId,
                  otherUserName: name,
                  managerId: _managerId,
                  otherUserRole: role,
                ),
              ),
            );
            _fetchChatList();
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: const Color(0xFF212E43),
                  backgroundImage: userPhoto.isNotEmpty
                      ? NetworkImage(userPhoto)
                      : null,
                  child: userPhoto.isEmpty
                      ? Text(initials,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              fontFamily: 'Poppins'))
                      : null,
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
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
                                      color: const Color(0xFF212E43),
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF394965).withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFF394965).withOpacity(0.2), width: 1),
                                  ),
                                  child: Text(
                                    role,
                                    style: const TextStyle(fontSize: 8.5, color: Color(0xFF394965), fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            timeStr,
                            style: TextStyle(
                              fontSize: 12,
                              color: isUnread ? const Color(0xFF394965) : const Color(0xFF7A8899),
                              fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ],
                      ),
                      if (propertyTitle.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2, bottom: 2),
                          child: Text(
                            "Property: $propertyTitle",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF394965),
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              lastMsg.isEmpty ? 'Tap to start conversation' : lastMsg,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: isUnread ? const Color(0xFF212E43) : const Color(0xFF7A8899),
                                fontWeight: isUnread ? FontWeight.w500 : FontWeight.normal,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ),
                          if (isUnread)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF394965), Color(0xFF212E43)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                unread > 99 ? '99+' : unread.toString(),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Poppins'),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorUI() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFFF15A4A).withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded, size: 54, color: Color(0xFFF15A4A)),
            ),
            const SizedBox(height: 20),
            Text(_errorMsg, style: const TextStyle(color: Color(0xFF212E43), fontWeight: FontWeight.bold, fontSize: 18, fontFamily: 'Poppins')),
            const SizedBox(height: 16),
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: _fetchChatList,
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF212E43),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
                child: const Text('Retry', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyUI() {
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
                size: 54,
                color: Color(0xFF394965),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No chats available',
              style: TextStyle(
                color: Color(0xFF212E43),
                fontWeight: FontWeight.bold,
                fontSize: 18,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Assign properties to start communicating with owners and renters.',
              textAlign: TextAlign.center,
              style: TextStyle(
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
