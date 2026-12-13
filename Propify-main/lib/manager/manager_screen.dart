import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/manager_providers.dart';

import 'package:http/http.dart' as http;
import '../login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'assigned_properties_screen.dart';
import 'manager_profile_screen.dart';
import 'maintenance_jobs_screen.dart';
import 'financial_report_screen.dart';
import 'rent_collection_screen.dart';
import 'package:propify/api_constants.dart';
import '../owner/owner_screen.dart';
import '../renter/renter_screen.dart';
import 'manager_chat_list_screen.dart';
import 'notification_screen.dart';
import '../widgets/skeleton_loaders.dart';
import '../widgets/profile_navbar_icon.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'activity_feed_screen.dart';
import 'manager_app_bar_actions.dart';
import 'property_detail_screen.dart';
import 'package:propify/utils/api_cache_helper.dart';
import 'package:propify/utils/badge_helper.dart';

// â”€â”€â”€ Theme Colors â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const _kNavy      = Color(0xFF212E43);
const _kCyan      = Color(0xFF394965);
const _kAqua      = Color(0xFF394965);
const _kSky       = Color(0xFF394965);
const _kBg        = Color(0xFFF4F9FA);
const _kCard      = Color(0xFFFFFFFF);
const _kDivider   = Color(0xFFE5EFF5);
const _kTextHead  = Color(0xFF212E43);
const _kTextMuted = Color(0xFF7A8899);
const _kSuccess   = Color(0xFF2CA363);
const _kWarning   = Color(0xFFF15A4A);
const _kDarkNavy  = Color(0xFF212E43);


// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class ManagerScreen extends ConsumerStatefulWidget {
  final String username;
  final String email;
  final String phone;
  final String managerId;
  final bool isOwnerMode;

  const ManagerScreen({
    super.key,
    required this.username,
    required this.email,
    required this.phone,
    required this.managerId,
    this.isOwnerMode = false,
  });

  @override
  ConsumerState<ManagerScreen> createState() => _ManagerScreenState();
}

class _ManagerScreenState extends ConsumerState<ManagerScreen> {

  int currentIndex = 0;
  DateTime? _lastBackPressed;

  int get assignedProperties => ref.watch(managerDashboardProvider).assignedProperties;
  int get pendingRent => ref.watch(managerDashboardProvider).pendingRent;
  int get maintenanceJobs => ref.watch(managerDashboardProvider).maintenanceJobs;
  int get unreadMessages => ref.watch(managerDashboardProvider).unreadMessages;
  List get activityFeed => ref.watch(managerDashboardProvider).activityFeed;
  bool get loading => ref.watch(managerDashboardProvider).isLoading && activityFeed.isEmpty;

  Timer? _refreshTimer;
  StreamSubscription? _eventSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchDashboardRiverpod();
    });

    // 🔥 Auto refresh every 10 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchDashboardRiverpod();
    });

    // Auto-refresh on events
    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _fetchDashboardRiverpod();
    });
  }

  void _fetchDashboardRiverpod() {
    if (widget.managerId.isNotEmpty) {
      ref.read(managerDashboardProvider.notifier).fetchDashboard(widget.managerId);
      fetchUnreadChatCount();
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _eventSubscription?.cancel();
    super.dispose();
  }



  /// 🔥 DASHBOARD API
  Future fetchDashboard() async {
    if (widget.managerId.isNotEmpty) {
      await ref.read(managerDashboardProvider.notifier).refreshDashboard(widget.managerId);
      await fetchUnreadChatCount();
    }
  }

  Future<void> fetchUnreadChatCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final mId = (prefs.get('user_id') ?? widget.managerId).toString();
      if (mId.isEmpty) return;

      final uri = Uri.parse('${ApiConstants.apiUrl}manager/chat/conversations');
      final response = await http.post(
        uri,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({'manager_id': mId}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == true) {
          List allChats = data['data'] ?? [];
          int totalUnread = 0;
          for (var chat in allChats) {
            bool isSelf = chat['user_id']?.toString() == mId;
            if (!isSelf) {
              totalUnread += int.tryParse(chat['unread_count'].toString()) ?? 0;
            }
          }
          ref.read(managerDashboardProvider.notifier).setUnreadMessages(totalUnread);
        }
      }
    } catch (e) {
      debugPrint("Error fetching unread chat count: $e");
    }
  }

  Future<void> logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _showSearch() {
    final myProperties = ref.read(managerPropertiesProvider).activeProperties;
    String searchQuery = '';
    List<dynamic> searchResults = [];
    final searchController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) {
          void updateSearch(String query) {
            setModalState(() {
              searchQuery = query;
              if (query.isEmpty) {
                searchResults = [];
              } else {
                final q = query.toLowerCase();
                searchResults = myProperties.where((p) {
                  final title = p['title']?.toString().toLowerCase() ?? '';
                  final city = p['city']?.toString().toLowerCase() ?? '';
                  final rent = p['rent_amount']?.toString() ?? '';
                  final renter = p['renter_name']?.toString().toLowerCase() ?? '';
                  return title.contains(q) || city.contains(q) || rent.contains(q) || renter.contains(q);
                }).toList();
              }
            });
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Container(
              padding: const EdgeInsets.all(20),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const Text("Search",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF212E43))),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(50),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF394965).withOpacity(0.08),
                          spreadRadius: 0,
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: searchController,
                      autofocus: true,
                      onChanged: updateSearch,
                      style: const TextStyle(
                        color: Color(0xFF212E43),
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: "Search properties, tenants...",
                        hintStyle: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Color(0xFF394965),
                        ),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded,
                                    size: 18, color: Colors.grey),
                                onPressed: () {
                                  searchController.clear();
                                  updateSearch('');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(50),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (searchQuery.isEmpty) ...[
                    const Text("Quick Links",
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          label: const Text("Properties", style: TextStyle(fontSize: 12)),
                          backgroundColor: const Color(0xFF394965).withOpacity(0.1),
                          labelStyle: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold),
                          onPressed: () {
                            Navigator.pop(context);
                            setState(() => currentIndex = 1);
                          },
                        ),
                        ActionChip(
                          label: const Text("Rent Collection", style: TextStyle(fontSize: 12)),
                          backgroundColor: const Color(0xFF394965).withOpacity(0.1),
                          labelStyle: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold),
                          onPressed: () {
                            Navigator.pop(context);
                            setState(() => currentIndex = 2);
                          },
                        ),
                        ActionChip(
                          label: const Text("Maintenance", style: TextStyle(fontSize: 12)),
                          backgroundColor: const Color(0xFF394965).withOpacity(0.1),
                          labelStyle: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold),
                          onPressed: () {
                            Navigator.pop(context);
                            setState(() => currentIndex = 3);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ] else ...[
                    const Text("Results",
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Expanded(
                      child: searchResults.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.search_off_rounded,
                                      size: 40, color: Colors.grey[300]),
                                  const SizedBox(height: 12),
                                  Text(
                                    "No properties found",
                                    style: TextStyle(
                                        color: Colors.grey[400],
                                        fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: searchResults.length,
                              itemBuilder: (context, index) {
                                final prop = searchResults[index];
                                String rawImage =
                                    prop["image"]?.toString() ?? "";
                                String imageUrl = rawImage.startsWith("http")
                                    ? rawImage
                                    : ApiConstants.baseUrl + rawImage;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: Colors.grey.shade100),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF212E43)
                                            .withOpacity(0.02),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        imageUrl,
                                        width: 55,
                                        height: 55,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          width: 55,
                                          height: 55,
                                          color: Colors.grey[100],
                                          child: const Icon(
                                              Icons.image_not_supported,
                                              size: 20,
                                              color: Colors.grey),
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      prop['title'] ?? 'Unknown Property',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: Color(0xFF212E43)),
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.location_on,
                                              size: 12, color: Colors.grey),
                                          const SizedBox(width: 2),
                                          Expanded(
                                            child: Text(
                                              "${prop['city'] ?? ''}",
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    trailing: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          "PKR ${prop['rent_amount'] ?? '0'}",
                                          style: const TextStyle(
                                              color: Color(0xFF394965),
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12),
                                        ),
                                        const SizedBox(height: 4),
                                        const Icon(
                                            Icons.arrow_forward_ios_rounded,
                                            size: 12,
                                            color: Colors.grey),
                                      ],
                                    ),
                                    onTap: () {
                                      Navigator.pop(context);
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              PropertyDetailScreen(
                                            propertyId:
                                                prop["id"].toString(),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                  ]
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    List pages = [
      dashboardPage(),
      const AssignedPropertiesScreen(),
      rentPage(),
      const MaintenanceJobsScreen(),
      ManagerChatListScreen(managerId: widget.managerId),
    ];

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        if (currentIndex != 0) {
          setState(() => currentIndex = 0);
          return;
        }
        
        final now = DateTime.now();
        if (_lastBackPressed == null || now.difference(_lastBackPressed!) > const Duration(seconds: 2)) {
          _lastBackPressed = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("Press back again to exit Propify", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
              backgroundColor: _kNavy,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              margin: const EdgeInsets.only(bottom: 20, left: 20, right: 20),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: _kBg,
        // ── Back-to-dashboard AppBar for non-dashboard tabs ──
        appBar: currentIndex != 0
            ? AppBar(
                backgroundColor: Colors.white,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _kDarkNavy, size: 18),
                  onPressed: () => setState(() => currentIndex = 0),
                  tooltip: 'Back to Dashboard',
                ),
                titleSpacing: 0,
                title: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: _kCyan,
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(
                        child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        _tabLabel(currentIndex),
                        style: const TextStyle(
                          color: _kDarkNavy,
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
                        color: _kCyan.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _kCyan.withOpacity(0.3), width: 0.8),
                      ),
                      child: const Text(
                        "Manager",
                        style: TextStyle(
                          color: _kCyan,
                          fontSize: 8.0,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: const Color(0xFFE5EFF5)),
                ),
                actions: buildManagerAppBarActions(context),
              )
            : null,
        body: loading
            ? ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: 4,
                itemBuilder: (_, __) => const PropertyCardSkeleton(),
              )
            : pages[currentIndex],

        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: _kNavy.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: BottomNavigationBar(
            currentIndex: currentIndex,
            selectedItemColor: _kCyan,
            unselectedItemColor: Colors.grey.shade500,
            backgroundColor: Colors.white,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 0.2),
            unselectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
            type: BottomNavigationBarType.fixed,
            onTap: (index) {
              setState(() {
                currentIndex = index;
              });
              if (index == 0) {
                fetchDashboard();
              }
              if (index == 1) {
                BadgeHelper.clearNotificationsByType(role: 'manager', type: 'property');
              }
              if (index == 2) {
                BadgeHelper.clearNotificationsByType(role: 'manager', type: 'rent');
                BadgeHelper.clearNotificationsByType(role: 'manager', type: 'payment');
                BadgeHelper.clearNotificationsByType(role: 'manager', type: 'report');
              }
              if (index == 3) {
                BadgeHelper.clearNotificationsByType(role: 'manager', type: 'assignment');
                BadgeHelper.clearNotificationsByType(role: 'manager', type: 'maintenance');
              }
            },
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: "Home",
              ),
              const BottomNavigationBarItem(
                icon: NotificationBadge(
                  role: 'manager',
                  badgeType: 'property',
                  child: Icon(Icons.apartment_outlined),
                ),
                activeIcon: NotificationBadge(
                  role: 'manager',
                  badgeType: 'property',
                  child: Icon(Icons.apartment_rounded),
                ),
                label: "Props",
              ),
              const BottomNavigationBarItem(
                icon: NotificationBadge(
                  role: 'manager',
                  badgeType: 'rent',
                  child: Icon(Icons.payments_outlined),
                ),
                activeIcon: NotificationBadge(
                  role: 'manager',
                  badgeType: 'rent',
                  child: Icon(Icons.payments_rounded),
                ),
                label: "Rent",
              ),
              const BottomNavigationBarItem(
                icon: NotificationBadge(
                  role: 'manager',
                  badgeType: 'assignment', // Jobs / Maintenance
                  child: Icon(Icons.build_outlined),
                ),
                activeIcon: NotificationBadge(
                  role: 'manager',
                  badgeType: 'assignment',
                  child: Icon(Icons.build_rounded),
                ),
                label: "Jobs",
              ),
              BottomNavigationBarItem(
                icon: const NotificationBadge(
                  role: 'manager',
                  forChat: true,
                  child: Icon(Icons.chat_bubble_outline),
                ),
                activeIcon: const NotificationBadge(
                  role: 'manager',
                  forChat: true,
                  child: Icon(Icons.chat_bubble_rounded),
                ),
                label: "Chat",
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 🔥 DASHBOARD PAGE
  Widget dashboardPage() {

    return SafeArea(
      child: Column(
        children: [
          /// HEADER (STATIC)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Color(0xFFE5EFF5), width: 1),
              ),
            ),
            child: Row(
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            "Propify",
                            style: const TextStyle(
                              color: Color(0xFF212E43),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              fontFamily: 'Poppins',
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF394965).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFF394965).withOpacity(0.3), width: 1),
                            ),
                            child: const Text(
                              "Manager",
                              style: TextStyle(
                                color: Color(0xFF394965),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        widget.isOwnerMode ? "Owner Manager Mode" : "Property Manager",
                        style: const TextStyle(
                          color: Color(0xFF7A8899),
                          fontSize: 11,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.swap_horiz, color: Color(0xFF212E43), size: 26),
                  tooltip: "Switch Role",
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onSelected: (value) async {
                    if (value == 'manager') return; // already here

                    final prefs = await SharedPreferences.getInstance();
                    final name = prefs.getString('username') ?? 'User';
                    final email = prefs.getString('email') ?? '';
                    final phone = prefs.getString('phone') ?? '';
                    final isSelf = prefs.getBool('is_self_managed') ?? false;

                    if (value == 'owner') {
                      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => OwnerScreen(username: name, email: email, phone: phone, isSelfManaged: isSelf)), (route) => route.isFirst);
                    } else if (value == 'renter') {
                      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => RenterScreen(username: name, email: email, phone: phone)), (route) => route.isFirst);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'owner', child: Row(children: [Icon(Icons.home_work_outlined, color: Colors.black54), SizedBox(width: 8), Text("Owner Mode")])),
                    const PopupMenuItem(value: 'manager', child: Row(children: [Icon(Icons.admin_panel_settings, color: Color(0xFF394965)), SizedBox(width: 8), Text("Manager Mode", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF394965)))])),
                    const PopupMenuItem(value: 'renter', child: Row(children: [Icon(Icons.search_outlined, color: Colors.black54), SizedBox(width: 8), Text("Renter Mode")])),
                  ],
                ),
                const ProfileNavBarIcon(iconColor: Color(0xFF212E43)),
                NotificationBadge(
                  role: 'manager',
                  child: IconButton(
                    icon: const Icon(Icons.notifications_outlined, color: Color(0xFF212E43), size: 24),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationScreen(role: 'manager'),
                        ),
                      ).then((_) => fetchDashboard());
                    },
                    tooltip: "Notifications",
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),

          /// 🔥 OVAL SEARCH BAR (STATIC)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(color: _kNavy.withOpacity(0.06), blurRadius: 15, offset: const Offset(0, 4)),
                ],
                border: Border.all(color: _kDivider),
              ),
              child: TextField(
                readOnly: true,
                onTap: _showSearch,
                decoration: InputDecoration(
                  hintText: "Search properties, tenants...",
                  hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded, color: _kCyan),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
              ),
            ),
          ),

          /// SCROLLABLE DASHBOARD CONTENT
          Expanded(
            child: RefreshIndicator(
              onRefresh: fetchDashboard,
              color: _kCyan,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    /// 🔥 PROFESSIONAL UNIFIED OVERVIEW
                    Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_kNavy, _kCyan],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: _kNavy.withOpacity(0.25), blurRadius: 15, offset: const Offset(0, 8)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Portfolio Overview",
                      style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.5),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildOverviewStat("Properties", assignedProperties.toString(), Icons.apartment),
                        Container(width: 1, height: 40, color: Colors.white24),
                        _buildOverviewStat("Unpaid", pendingRent.toString(), Icons.warning_amber_rounded),
                        Container(width: 1, height: 40, color: Colors.white24),
                        _buildOverviewStat("Jobs", maintenanceJobs.toString(), Icons.build_circle_outlined),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// 🔥 SLEEK QUICK ACTIONS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  _buildSleekQuickAction(
                    "Financial Reports",
                    "View detailed rent collection",
                    Icons.bar_chart_rounded,
                    _kNavy,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FinancialReportScreen())),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            /// 🔥 QUICK OVERVIEW / ACTIVITY FEED
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Manager Activity Feed",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _kTextHead,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      if (activityFeed.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ManagerActivityFeedScreen(
                                  initialActivities: activityFeed,
                                  managerId: widget.managerId,
                                ),
                              ),
                            );
                          },
                          child: const Text(
                            "View All",
                            style: TextStyle(
                              color: Color(0xFF394965),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (activityFeed.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Text("No recent activities", style: TextStyle(color: Colors.grey, fontFamily: 'Poppins')),
                      ),
                    )
                   else
                    ...activityFeed.take(3).map((activity) {
                      // Map icon string from backend → Flutter IconData
                      final iconStr = activity['icon'] ?? '';
                      IconData icon;
                      switch (iconStr) {
                        case 'handshake_rounded':
                          icon = Icons.handshake_rounded;
                          break;
                        case 'cancel_rounded':
                          icon = Icons.cancel_rounded;
                          break;
                        case 'check_circle_rounded':
                          icon = Icons.check_circle_rounded;
                          break;
                        case 'pending_actions_rounded':
                          icon = Icons.pending_actions_rounded;
                          break;
                        case 'construction_rounded':
                        default:
                          icon = Icons.construction_rounded;
                      }

                      Color color = _kCyan;
                      if (activity['type'] == 'warning') {
                        color = _kWarning;
                      } else if (activity['type'] == 'success') {
                        color = _kSuccess;
                      } else if (activity['type'] == 'info') {
                        color = _kNavy;
                      }
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildActivityItem(
                          icon: icon,
                          iconBg: color.withOpacity(0.1),
                          iconColor: color,
                          title: activity['title'] ?? "",
                          subtitle: activity['subtitle'] ?? "",
                          trailingText: activity['trailingText'] ?? "",
                          trailingColor: color,
                        ),
                      );
                    }).toList(),
                ],
              ),
            ),

            const SizedBox(height: 20),

            /// ðŸ”¥ SWITCH BACK TO OWNER MODE (Card)
            if (widget.isOwnerMode)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                    shadowColor: _kNavy.withOpacity(0.3),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [_kNavy, _kCyan],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.swap_horiz_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Switch to Owner Mode",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  "Return to your owner dashboard",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 30),
                  ],
                ), // Column
              ), // SingleChildScrollView
            ), // RefreshIndicator
          ), // Expanded
        ], // Column (SafeArea child)
      ), // Column
    ); // SafeArea
  }

  /// RENT PAGE
  Widget rentPage() {
    return const RentCollectionScreen(propertyId: "");
  }

  /// Helper: label for back AppBar
  String _tabLabel(int index) {
    switch (index) {
      case 1: return 'Properties';
      case 2: return 'Rent Collection';
      case 3: return 'Maintenance';
      case 4: return 'Chat';
      default: return 'Dashboard';
    }
  }

  /// SECTION TITLE
  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  /// STAT CARD
  /// 🔥 OVERVIEW STAT WIDGET
  Widget _buildOverviewStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  /// 🔥 SLEEK QUICK ACTION WIDGET
  Widget _buildSleekQuickAction(String title, String subtitle, IconData icon, Color color, VoidCallback onTap, {int? badge}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kDivider),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _kTextHead)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: _kTextMuted, fontSize: 12)),
                ],
              ),
            ),
            if (badge != null && badge > 0)
              Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(12)),
                child: Text(badge.toString(), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey, size: 16),
          ],
        ),
      ),
    );
  }


  Widget _buildActivityItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String trailingText,
    required Color trailingColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: _kDivider),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: _kTextHead,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _kTextMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: trailingColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              trailingText,
              style: TextStyle(
                color: trailingColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


