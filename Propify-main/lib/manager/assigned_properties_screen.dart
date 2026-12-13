import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'property_detail_screen.dart'; // âœ… ADDED
import 'package:propify/api_constants.dart';
import 'package:propify/utils/api_cache_helper.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/manager_providers.dart';

import 'manager_app_bar_actions.dart'; // âœ… ADDED
import 'package:propify/utils/app_event_bus.dart';

// â”€â”€â”€ Theme Colors â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const _kNavy      = Color(0xFF212E43);
const _kCyan      = Color(0xFF394965);
const _kAqua      = Color(0xFFD5E0E7);
const _kSky       = Color(0xFFBACBD4);
const _kBg        = Color(0xFFF4F9FA);
const _kCard      = Color(0xFFFFFFFF);
const _kDivider   = Color(0xFFE5EFF5);
const _kTextHead  = Color(0xFF212E43);
const _kTextMuted = Color(0xFF7A8899);
const _kSuccess   = Color(0xFF2CA363);
const _kWarning   = Color(0xFFF15A4A);

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class AssignedPropertiesScreen extends ConsumerStatefulWidget {
  const AssignedPropertiesScreen({super.key});

  @override
  ConsumerState<AssignedPropertiesScreen> createState() =>
      _AssignedPropertiesScreenState();
}

class _AssignedPropertiesScreenState extends ConsumerState<AssignedPropertiesScreen> {

  List get pendingRequests => ref.watch(managerPropertiesProvider).pendingRequests;
  List get activeProperties => ref.watch(managerPropertiesProvider).activeProperties;
  int get total => ref.watch(managerPropertiesProvider).total;
  int get active => ref.watch(managerPropertiesProvider).active;
  int get pending => ref.watch(managerPropertiesProvider).pending;
  bool get loading => ref.watch(managerPropertiesProvider).isLoading && pendingRequests.isEmpty && activeProperties.isEmpty;

  Timer? _refreshTimer;
  StreamSubscription? _eventSubscription;

  String searchKeyword = "";
  String propertyTypeFilter = "All"; // "All", "Self", "Assign"
  String statusFilter = "All";

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchPropertiesRiverpod();
    });

    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchPropertiesRiverpod();
    });

    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _fetchPropertiesRiverpod();
    });
  }

  void _fetchPropertiesRiverpod() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? managerId = prefs.getString("manager_id");
    if (managerId != null && managerId.isNotEmpty) {
      ref.read(managerPropertiesProvider.notifier).fetchProperties(managerId);
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _eventSubscription?.cancel();
    super.dispose();
  }

  /// FETCH PROPERTIES
  Future fetchAssignedProperties() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? managerId = prefs.getString("manager_id");
    if (managerId != null && managerId.isNotEmpty) {
      await ref.read(managerPropertiesProvider.notifier).refreshProperties(managerId);
    }
  }

  /// ACCEPT API
  Future acceptAssignment(String assignmentId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? managerId = prefs.getString("manager_id");
    if (managerId != null && managerId.isNotEmpty) {
      await ref.read(managerPropertiesProvider.notifier).acceptAssignment(managerId, assignmentId, context);
    }
  }

  /// DECLINE API
  Future declineAssignment(String assignmentId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? managerId = prefs.getString("manager_id");
    if (managerId != null && managerId.isNotEmpty) {
      await ref.read(managerPropertiesProvider.notifier).declineAssignment(managerId, assignmentId, context);
    }
  }

  String imageUrl(String path){
    return "${ApiConstants.baseUrl}$path";
  }

  String _formatAmount(dynamic val) {
    if (val == null) return "0";
    double amount = 0;
    if (val is int) amount = val.toDouble();
    else if (val is double) amount = val;
    else if (val is String) amount = double.tryParse(val) ?? 0;
    
    String formatted = amount.toStringAsFixed(0);
    // Add comma separators
    final parts = <String>[];
    for (int i = formatted.length; i > 0; i -= 3) {
      int start = (i - 3 < 0) ? 0 : i - 3;
      parts.insert(0, formatted.substring(start, i));
    }
    return parts.join(",");
  }

  List getFilteredList(List rawList) {
    return rawList.where((item) {
      // 1. Search filter
      bool matchesSearch = searchKeyword.isEmpty || 
          (item["property_title"] ?? "").toString().toLowerCase().contains(searchKeyword.toLowerCase()) ||
          (item["city"] ?? "").toString().toLowerCase().contains(searchKeyword.toLowerCase());
      
      // 2. Toggle filter
      bool isSelf = item["is_self_managed"] == true;
      bool matchesToggle = propertyTypeFilter == "All" ||
          (propertyTypeFilter == "Self" && isSelf) ||
          (propertyTypeFilter == "Assign" && !isSelf);
      
      return matchesSearch && matchesToggle;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: loading
          ? const Center(child: CircularProgressIndicator(color: _kCyan))
          : Column(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    children: [
                      // Oval Search Bar
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: _kBg,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: _kDivider),
                        ),
                        child: TextField(
                          onChanged: (val) {
                            setState(() {
                              searchKeyword = val;
                            });
                          },
                          decoration: InputDecoration(
                            hintText: "Search Properties...",
                            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                            prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
                            suffixIcon: PopupMenuButton<String>(
                              icon: Icon(Icons.filter_list, color: Colors.grey.shade600),
                              onSelected: (val) {
                                setState(() {
                                  statusFilter = val;
                                });
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(value: "All", child: Text("All")),
                                const PopupMenuItem(value: "Active", child: Text("Active")),
                                const PopupMenuItem(value: "Pending", child: Text("Pending")),
                              ],
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Self / Assign Toggle
                      Container(
                        width: double.infinity,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _kBg,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => propertyTypeFilter = "All"),
                                child: Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: propertyTypeFilter == "All" ? _kCyan : Colors.transparent,
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text("All", style: TextStyle(
                                    color: propertyTypeFilter == "All" ? Colors.white : _kTextMuted,
                                    fontWeight: FontWeight.bold
                                  )),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => propertyTypeFilter = "Self"),
                                child: Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: propertyTypeFilter == "Self" ? _kCyan : Colors.transparent,
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text("Self Manage", style: TextStyle(
                                    color: propertyTypeFilter == "Self" ? Colors.white : _kTextMuted,
                                    fontWeight: FontWeight.bold
                                  )),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => propertyTypeFilter = "Assign"),
                                child: Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: propertyTypeFilter == "Assign" ? _kCyan : Colors.transparent,
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text("Assigned", style: TextStyle(
                                    color: propertyTypeFilter == "Assign" ? Colors.white : _kTextMuted,
                                    fontWeight: FontWeight.bold
                                  )),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                /// CONTENT
                Expanded(
                  child: buildContent(),
                )
              ],
            ),
    );
  }

  Widget buildContent() {
    List sourceList = [];
    if (statusFilter == "All") {
      sourceList = [...pendingRequests, ...activeProperties];
    } else if (statusFilter == "Active") {
      sourceList = activeProperties;
    } else if (statusFilter == "Pending") {
      sourceList = pendingRequests;
    }

    List filteredList = getFilteredList(sourceList);

    if (filteredList.isEmpty) {
      return RefreshIndicator(
        onRefresh: fetchAssignedProperties,
        color: _kCyan,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Lottie.asset('assets/Home.json', width: 120, height: 120, repeat: false),
                  const SizedBox(height: 16),
                  const Text("No properties found", style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: fetchAssignedProperties,
      color: _kCyan,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: filteredList.map((e) {
          bool isRequest = pendingRequests.contains(e);
          return propertyCard(e, isRequest);
        }).toList(),
      ),
    );
  }

  /// ðŸ”¥ UPDATED CARD WITH NAVIGATION
  Widget propertyCard(var item, bool isRequest) {
    Widget card = Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(
            color: isRequest ? _kWarning : _kDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                height: 140,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey[200],
                  image: item["primary_image"] != null
                      ? DecorationImage(
                          image: NetworkImage(
                              imageUrl(item["primary_image"])),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: item["primary_image"] == null
                    ? Center(
                        child: Icon(Icons.image_not_supported_outlined,
                            color: Colors.grey[400], size: 40))
                    : null,
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (item["is_self_managed"] == true)
                        ? _kCyan.withOpacity(0.9)
                        : const Color(0xFF3B82F6).withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    (item["is_self_managed"] == true) ? "Self Manage" : "Assigned",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item["property_title"] ?? "",
            style: const TextStyle(
                fontSize: 16,
                color: _kTextHead,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            "Owner: ${item["owner_name"]} · ${item["city"]}",
            style: const TextStyle(color: _kTextMuted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  "Rent: PKR ${item["rent_amount"]}",
                  style: const TextStyle(
                      color: _kNavy,
                      fontSize: 15,
                      fontWeight: FontWeight.bold),
                ),
              ),
              if (item["total_paid"] != null && !isRequest)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF107C41).withOpacity(0.15),
                        const Color(0xFF22C55E).withOpacity(0.10),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF107C41).withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.account_balance_wallet_outlined, size: 13, color: Color(0xFF107C41)),
                      const SizedBox(width: 4),
                      Text(
                        "PKR ${_formatAmount(item["total_paid"])}",
                        style: const TextStyle(
                          color: Color(0xFF107C41),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (item["total_paid"] != null && !isRequest && (item["total_paid"] as num) > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                "Total Collected: PKR ${_formatAmount(item["total_paid"])}",
                style: TextStyle(color: Colors.grey[500], fontSize: 11),
              ),
            ),
          const SizedBox(height: 10),

          if (isRequest)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text("Accept Assignment", style: TextStyle(fontWeight: FontWeight.bold)),
                          content: const Text(
                              "Are you sure you want to accept this property?"),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              child: const Text("Cancel",
                                  style: TextStyle(color: Colors.grey)),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                acceptAssignment(item["assignment_id"]);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _kNavy,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text("Accept"),
                            )
                          ],
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _kNavy,
                      side: const BorderSide(color: _kNavy),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text("Accept"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text("Decline Assignment", style: TextStyle(fontWeight: FontWeight.bold)),
                          content: const Text(
                              "Are you sure you want to decline this request?"),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              child: const Text("Cancel",
                                  style: TextStyle(color: Colors.grey)),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red),
                              onPressed: () {
                                Navigator.pop(context);
                                declineAssignment(item["assignment_id"]);
                              },
                              child: const Text("Decline"),
                            )
                          ],
                        ),
                      );
                    },
                    child: const Text("Decline"),
                  ),
                )
              ],
            )
        ],
      ),
    );

    /// âœ… ONLY ACTIVE CLICKABLE
    if(!isRequest){
      return GestureDetector(
        onTap: (){
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PropertyDetailScreen(
                propertyId: item["property_id"].toString(),
              ),
            ),
          );
        },
        child: card,
      );
    }

    return card;
  }
}


