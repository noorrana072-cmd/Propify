import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'owner_app_bar_actions.dart';

class AssignManagerScreen extends StatefulWidget {
  final String propertyId;

  const AssignManagerScreen({
    super.key,
    required this.propertyId,
  });

  @override
  State<AssignManagerScreen> createState() =>
      _AssignManagerScreenState();
}

class _AssignManagerScreenState
    extends State<AssignManagerScreen> {
  final searchController = TextEditingController();
  String selectedFilter = "All";
  String? assigningManagerId;
  bool loadingManagers = true;
  List<Map<String, dynamic>> allManagers = [];

  final String baseUrl =
      "${ApiConstants.baseUrl}";

  @override
  void initState() {
    super.initState();
    fetchManagers();
  }

  /// FETCH MANAGERS
  Future<void> fetchManagers() async {
    setState(() {
      loadingManagers = true;
    });
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String ownerId = prefs.getString("user_id") ?? "";

      var response = await Dio().get(
        "${baseUrl}api/managers",
        queryParameters: {"owner_id": ownerId},
        options: Options(
          headers: {"Accept": "application/json"},
        ),
      );

      debugPrint("MANAGERS RESPONSE: ${response.data}");

      setState(() {
        allManagers = List<Map<String, dynamic>>.from(
          response.data["data"] ?? [],
        );
        loadingManagers = false;
      });
    } catch (e) {
      debugPrint("FETCH MANAGERS ERROR: $e");
      setState(() {
        loadingManagers = false;
      });
    }
  }

  List<Map<String, dynamic>> get filteredManagers {
    List<Map<String, dynamic>> list = allManagers;

    if (searchController.text.isNotEmpty) {
      list = list
          .where((m) => (m["name"]?.toString() ?? "")
              .toLowerCase()
              .contains(
                  searchController.text.toLowerCase()))
          .toList();
    }

    if (selectedFilter == "Available") {
      list = list
          .where((m) => m["status"] == "Available")
          .toList();
    } else if (selectedFilter == "Busy") {
      list = list
          .where((m) => m["status"] == "Busy")
          .toList();
    }

    return list;
  }

  /// ASSIGN MANAGER API
  Future<void> assignManager(
      String managerId, String managerName) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Assign Manager",
            style:
                TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
            "Are you sure you want to assign $managerName to this property?"),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),
            child: const Text("No",
                style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF212E43),
              foregroundColor: Colors.white,
            ),
            child: const Text("Yes, Assign"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      assigningManagerId = managerId;
    });

    try {
      // ? GET OWNER ID for self-manage detection
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String ownerId = prefs.getString("user_id") ?? "";

      var response = await Dio().post(
        "${baseUrl}api/assign_manager",
        data: {
          "property_id": widget.propertyId,
          "manager_id": managerId,
          "owner_id": ownerId,  // ? NEW — backend uses this for self-manage check
        },
        options: Options(
          headers: {"Accept": "application/json"},
          contentType:
              "application/x-www-form-urlencoded",
        ),
      );

      debugPrint("ASSIGN RESPONSE: ${response.data}");

      if (response.data["status"] == true) {
        // --- SMART CACHE: Save assigned manager locally ---
        try {
          SharedPreferences prefs = await SharedPreferences.getInstance();
          String cacheKey = "local_assigned_manager_${widget.propertyId}";
          await prefs.setString(cacheKey, jsonEncode({
            "manager_id": managerId,
            "manager_name": managerName,
            "owner_id": ownerId
          }));
          
          // Add to a global list of assigned managers for the chat screen
          List<String> assignedList = prefs.getStringList("local_assigned_managers_list_$ownerId") ?? [];
          Map<String, dynamic> newManager = {
             "manager_id": managerId,
             "manager_name": managerName
          };
          // Check if already in list, if not add
          bool exists = assignedList.any((str) => jsonDecode(str)["manager_id"] == managerId);
          if (!exists) {
            assignedList.add(jsonEncode(newManager));
            await prefs.setStringList("local_assigned_managers_list_$ownerId", assignedList);
          }
        } catch(e) {
          debugPrint("Cache error: $e");
        }
        // ------------------------------------------------

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                "$managerName assigned! Request sent."),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        String msg = "";
        var errors = response.data["errors"];
        if (errors != null) {
          errors.forEach((key, value) {
            msg += "${value[0]}\n";
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg.isNotEmpty
                ? msg
                : response.data["message"] ??
                    "Failed to assign manager"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint("ASSIGN ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() {
      assigningManagerId = null;
    });
  }

  void showManagerProfile(
      Map<String, dynamic> manager) {
    String name = manager["name"]?.toString() ?? "";
    String city = manager["city"]?.toString() ?? "";
    String status =
        manager["status"]?.toString() ?? "Available";
    String rating =
        manager["rating"]?.toString() ?? "--";
    String experience =
        manager["experience"]?.toString() ?? "--";
    String properties =
        manager["properties"]?.toString() ??
            manager["total_properties"]?.toString() ??
            "--";
    String managerId = manager["id"]?.toString() ?? "";

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),

            CircleAvatar(
              radius: 35,
              backgroundColor:
                  const Color(0xFF394965).withOpacity(0.2),
              child: Text(
                name.isNotEmpty
                    ? name
                        .split(" ")
                        .map((e) => e[0])
                        .take(2)
                        .join()
                    : "M",
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF394965),
                ),
              ),
            ),

            const SizedBox(height: 12),

            Text(name,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            Text(
                "Property Manager${city.isNotEmpty ? ' · $city' : ''}",
                style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 13)),

            const SizedBox(height: 16),

            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceAround,
              children: [
                if (rating != "--")
                  _profileStat(rating, "Rating",
                      Icons.star, Colors.amber),
                if (experience != "--")
                  _profileStat("$experience yrs",
                      "Experience", Icons.work_outline,
                      Colors.blue),
                if (properties != "--")
                  _profileStat(properties, "Properties",
                      Icons.home_outlined, Colors.green),
              ],
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: status == "Available"
                    ? Colors.green.withOpacity(0.1)
                    : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: status == "Available"
                      ? Colors.green
                      : Colors.orange,
                ),
              ),
              child: Text(
                status,
                style: TextStyle(
                  color: status == "Available"
                      ? Colors.green
                      : Colors.orange,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: assigningManagerId == managerId
                    ? null
                    : () {
                        Navigator.pop(context);
                        if (assigningManagerId != null) return;
                        assignManager(managerId, name);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF394965),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(10)),
                ),
                child: const Text("Assign Manager",
                    style: TextStyle(
                        fontWeight: FontWeight.bold)),
              ),
            ),

            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _profileStat(String value, String label,
      IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14)),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600])),
      ],
    );
  }

  Widget managerCard(Map<String, dynamic> manager) {
    String name = manager["name"]?.toString() ?? "";
    String city = manager["city"]?.toString() ?? "";
    String status =
        manager["status"]?.toString() ?? "Available";
    String rating =
        manager["rating"]?.toString() ?? "";
    String experience =
        manager["experience"]?.toString() ?? "";
    String properties =
        manager["properties"]?.toString() ??
            manager["total_properties"]?.toString() ??
            "";
    String managerId = manager["id"]?.toString() ?? "";
    bool isAvailable = status == "Available";

    return GestureDetector(
      onTap: () => showManagerProfile(manager),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
                color: Colors.black12, blurRadius: 4)
          ],
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              children: [

                /// AVATAR
                CircleAvatar(
                  radius: 24,
                  backgroundColor:
                      const Color(0xFF394965).withOpacity(0.2),
                  child: Text(
                    name.isNotEmpty
                        ? name
                            .split(" ")
                            .map((e) => e[0])
                            .take(2)
                            .join()
                        : "M",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF394965),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(
                              fontWeight:
                                  FontWeight.bold,
                              fontSize: 15)),
                      Text(
                          "Property Manager${city.isNotEmpty ? ' · $city' : ''}",
                          style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12)),
                      if (rating.isNotEmpty ||
                          experience.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (rating.isNotEmpty)
                              "? $rating",
                            if (experience.isNotEmpty)
                              "$experience yrs exp",
                          ].join(" · "),
                          style: const TextStyle(
                              fontSize: 12,
                              color: Colors.amber,
                              fontWeight:
                                  FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                ),

                /// STATUS BADGE
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isAvailable
                        ? Colors.green.withOpacity(0.1)
                        : Colors.orange
                            .withOpacity(0.1),
                    borderRadius:
                        BorderRadius.circular(20),
                    border: Border.all(
                      color: isAvailable
                          ? Colors.green
                          : Colors.orange,
                    ),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: isAvailable
                          ? Colors.green
                          : Colors.orange,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            if (properties.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                "Managing $properties properties",
                style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12),
              ),
            ],

            const SizedBox(height: 10),

            /// ASSIGN BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: assigningManagerId == managerId
                    ? null
                    : () {
                        if (assigningManagerId != null) return;
                        assignManager(managerId, name);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      const Color(0xFF212E43),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(8)),
                ),
                child: assigningManagerId == managerId
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child:
                            CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text("Assign Manager",
                        style: TextStyle(
                            fontWeight:
                                FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildOwnerAppBar(context, "Assign Manager"),
      body: Column(
        children: [

          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [

                /// SEARCH
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(50),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF394965).withOpacity(0.10),
                        spreadRadius: 0,
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: searchController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      color: Color(0xFF212E43),
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      hintText: "Search manager by name...",
                      hintStyle: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF394965),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(50),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(50),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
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

                const SizedBox(height: 12),

                /// FILTER CHIPS
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      "All",
                      "Available",
                      "Busy",
                    ].map((filter) {
                      bool isSelected =
                          selectedFilter == filter;
                      return GestureDetector(
                        onTap: () => setState(() =>
                            selectedFilter = filter),
                        child: Container(
                          margin: const EdgeInsets
                              .only(right: 8),
                          padding:
                              const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF394965)
                                : Colors.white,
                            borderRadius:
                                BorderRadius.circular(
                                    20),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF394965)
                                  : Colors
                                      .grey.shade300,
                            ),
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.black87,
                              fontSize: 12,
                              fontWeight:
                                  FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          /// LIST
          Expanded(
            child: loadingManagers
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFF394965)))
                : allManagers.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Icon(Icons.people_outline,
                                size: 60,
                                color: Colors.grey[400]),
                            const SizedBox(height: 12),
                            const Text(
                                "No managers found",
                                style: TextStyle(
                                    color: Colors.grey)),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: fetchManagers,
                              child: const Text(
                                  "Try Again"),
                            ),
                          ],
                        ),
                      )
                    : filteredManagers.isEmpty
                        ? const Center(
                            child: Text(
                                "No results found",
                                style: TextStyle(
                                    color:
                                        Colors.grey)))
                        : ListView.builder(
                            padding:
                                const EdgeInsets.all(12),
                            itemCount:
                                filteredManagers.length,
                            itemBuilder:
                                (context, index) {
                              return managerCard(
                                  filteredManagers[
                                      index]);
                            },
                          ),
          ),
        ],
      ),
    );
  }
}


