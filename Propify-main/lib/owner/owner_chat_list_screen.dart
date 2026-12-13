import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'owner_chat_detail_screen.dart';
import 'owner_bottom_nav.dart';
import 'package:propify/api_constants.dart';
import 'owner_app_bar_actions.dart';
import 'package:lottie/lottie.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'package:dio/dio.dart' as dioPkg;
import 'package:propify/utils/time_utils.dart';

class OwnerChatListScreen extends StatefulWidget {
  const OwnerChatListScreen({super.key});

  @override
  State<OwnerChatListScreen> createState() => _OwnerChatListScreenState();
}

class _OwnerChatListScreenState extends State<OwnerChatListScreen> {
  bool _isLoading = true;
  String _errorMsg = '';
  List<dynamic> _chatList = [];
  String _ownerId = '';

  Timer? _timer;
  StreamSubscription? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _loadCacheAndFetch();

    // Silent background refresh every 15s — no spinner shown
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
      _ownerId = (prefs.get('user_id') ?? '').toString();
      final cacheKey = 'cache_owner_chat_list_$_ownerId';
      final cached = prefs.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        List decoded = jsonDecode(cached);
        if (mounted && decoded.isNotEmpty) {
          setState(() {
            _chatList = decoded;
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

  Future<void> _fetchChatList({bool silent = false, int retryCount = 0}) async {
    // Only show full-screen loader on first load (list is empty)
    if (!silent && _chatList.isEmpty && retryCount == 0) {
      setState(() {
        _isLoading = true;
        _errorMsg = '';
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      _ownerId = (prefs.get('user_id') ?? '').toString();

      // 1. Fetch active chats
      final uri = Uri.parse('${ApiConstants.apiUrl}owner_chat_list?owner_id=$_ownerId');
      final response = await http.get(uri);
      final data = jsonDecode(response.body);

      List<dynamic> activeManagerChats = [];
      if (data['status'] == true) {
        List allChats = data['data'] ?? [];
        activeManagerChats = allChats.where((chat) {
          bool isSelf = chat['user_id']?.toString() == _ownerId;
          String role = (chat['role'] ?? '').toString().toLowerCase();
          return !isSelf && role.contains('manager');
        }).toList();
      }

      // 2. Fetch assigned managers from properties using Dio
      List<dynamic> assignedManagers = [];
      try {
        final dioPkg.Dio dio = dioPkg.Dio();
        dioPkg.FormData formData = dioPkg.FormData.fromMap({"owner_id": _ownerId});
        
        final propRes = await dio.post(
          '${ApiConstants.apiUrl}owner_properties',
          data: formData,
        );
        
        if (propRes.statusCode == 200 && propRes.data != null) {
          final pData = propRes.data is String ? jsonDecode(propRes.data) : propRes.data;
          List props = pData['data'] ?? [];
          
          for (var prop in props) {
            final mId = prop['manager_id']?.toString();
            final mName = prop['manager_name']?.toString() ?? 'Assigned Manager';
            final mPhone = prop['manager_phone']?.toString() ?? ''; 
            
            // Exclude if self-managed (owner is manager)
            final oName = prop['owner_name']?.toString() ?? '';
            if (mName == oName && oName.isNotEmpty) continue;
            
            if (mId != null && mId != 'null' && mId.isNotEmpty && mId != '0' && mId != _ownerId) {
               bool inActive = activeManagerChats.any((c) => c['user_id']?.toString() == mId);
               if (!inActive) {
                  bool added = assignedManagers.any((c) => c['user_id']?.toString() == mId);
                  if (!added) {
                     assignedManagers.add({
                        'user_id': mId,
                        'name': mName,
                        'last_message': mPhone.isNotEmpty ? 'Phone: $mPhone' : 'Tap to start conversation',
                        'last_message_time': '',
                        'unread_count': 0,
                        'photo': '', 
                        'role': 'manager',
                        'property_title': prop['title']?.toString() ?? ''
                     });
                  }
               }
            }
          }
        }
      } catch (e) {
        debugPrint("Error fetching properties for managers: $e");
      }

      // 2.5 Fetch local fallback managers
      try {
        List<String> localList = prefs.getStringList("local_assigned_managers_list_$_ownerId") ?? [];
        for (String str in localList) {
          Map<String, dynamic> mData = jsonDecode(str);
          String mId = mData["manager_id"]?.toString() ?? "";
          String mName = mData["manager_name"]?.toString() ?? "Assigned Manager";
          
          if (mId.isNotEmpty && mId != "0" && mId != _ownerId) {
             bool inActive = activeManagerChats.any((c) => c['user_id']?.toString() == mId);
             bool alreadyInAssigned = assignedManagers.any((c) => c['user_id']?.toString() == mId);
             if (!inActive && !alreadyInAssigned) {
                    assignedManagers.add({
                        'user_id': mId,
                        'name': mName,
                        'last_message': 'Tap to start conversation',
                        'last_message_time': '',
                        'unread_count': 0,
                        'photo': '', 
                        'role': 'manager',
                        'property_title': mData["title"]?.toString() ?? ''
                    });
             }
          }
        }
      } catch (e) {
        debugPrint("Error fetching local managers: $e");
      }

      // 3. Combine and Sort both lists
      final combinedList = [...activeManagerChats, ...assignedManagers];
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
        await prefs.setString('cache_owner_chat_list_$_ownerId', jsonEncode(combinedList));
      } catch (_) {}

      if (mounted) {
        setState(() {
          _chatList = combinedList;
          _isLoading = false;
          _errorMsg = '';
        });
      }
    } catch (e) {
      if (mounted && _chatList.isEmpty) {
        if (!silent && retryCount < 2) {
          await Future.delayed(const Duration(milliseconds: 800));
          return _fetchChatList(silent: silent, retryCount: retryCount + 1);
        }
        // Only show error when there's nothing cached to show
        setState(() {
          _errorMsg = 'Error loading chats';
          _isLoading = false;
        });
      }
    }
  }

  String _smartTime(String? raw) {
    return AppTimeUtils.formatChatDateOrTime(raw);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: AppBar(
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
            Container(
              width: 28,
              height: 28,
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Color(0xFF394965),
                shape: BoxShape.circle,
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 8),
            Text(
              "Messages",
              style: const TextStyle(
                color: Color(0xFF212E43),
                fontWeight: FontWeight.bold,
                fontSize: 15,
                fontFamily: 'Poppins',
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF71717A).withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF71717A).withOpacity(0.3), width: 1),
              ),
              child: const Text(
                "Owner",
                style: TextStyle(
                  color: Color(0xFF71717A),
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        actions: const [],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF394965)))
          : _errorMsg.isNotEmpty
              ? _buildErrorUI()
              : _chatList.isEmpty
                  ? _buildEmptyUI()
                  : RefreshIndicator(
                      color: const Color(0xFF8B5CF6),
                      onRefresh: _fetchChatList,
                      child: ListView.separated(
                        itemCount: _chatList.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          indent: 76,
                          color: Colors.grey[200],
                        ),
                        itemBuilder: (context, index) {
                          return _buildTile(_chatList[index]);
                        },
                      ),
                    ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const OwnerFloatingActionButton(),
      bottomNavigationBar: const OwnerBottomNavBar(currentIndex: 4),
    );
  }

  Widget _buildTile(Map<String, dynamic> chat) {
    final name = (chat['name'] ?? 'Manager').toString();
    final lastMsg = (chat['last_message'] ?? '').toString().trim();
    final rawTime = (chat['last_message_time'] ?? '').toString();
    final managerId = (chat['user_id'] ?? '').toString();
    final managerImage = (chat['photo'] ?? '').toString();
    final unread = int.tryParse(chat['unread_count'].toString()) ?? 0;
    final propertyTitle = (chat['property_title'] ?? '').toString();

    final initials = name.isNotEmpty
        ? name.split(' ').map((e) => e[0]).take(2).join().toUpperCase()
        : 'M';

    final timeStr = _smartTime(rawTime);
    final isUnread = unread > 0;

    return InkWell(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OwnerChatDetailScreen(
              managerId: managerId,
              managerName: name,
              ownerId: _ownerId,
            ),
          ),
        );
        _fetchChatList();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // âœ… Avatar - Online Status logic removed from here
            CircleAvatar(
              radius: 26,
              backgroundColor: const Color(0xFF212E43),
              backgroundImage: managerImage.isNotEmpty
                  ? NetworkImage(managerImage)
                  : null,
              child: managerImage.isEmpty
                  ? Text(initials,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold))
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
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 12,
                          color: isUnread ? Colors.orange : Colors.grey[500],
                          fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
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
                        ),
                      ),
                    ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          lastMsg.isEmpty ? 'Tap to start conversation' : lastMsg,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: isUnread ? Colors.black87 : Colors.grey[500],
                            fontWeight: isUnread ? FontWeight.w500 : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (isUnread)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF25D366), // Bright Green
                            borderRadius: BorderRadius.circular(12), // Rounder
                          ),
                          child: Text(
                            unread > 99 ? '99+' : unread.toString(),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold),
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
    );
  }

  Widget _buildErrorUI() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.chat_bubble_outline, size: 60, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text(_errorMsg, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _fetchChatList,
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF212E43)),
            child: const Text('Retry', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyUI() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Lottie.asset('assets/Home.json', width: 120, height: 120, repeat: false),
          const SizedBox(height: 12),
          const Text('No chats available', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}


