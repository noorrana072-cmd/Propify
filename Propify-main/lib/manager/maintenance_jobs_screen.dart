import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'issue_detail_screen.dart';
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart'; // âœ… ADDED
import 'package:propify/utils/app_event_bus.dart';
import '../utils/api_cache_helper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/manager_providers.dart';

class MaintenanceJobsScreen extends ConsumerStatefulWidget {
  const MaintenanceJobsScreen({super.key});

  @override
  ConsumerState<MaintenanceJobsScreen> createState() =>
      _MaintenanceJobsScreenState();
}

class _MaintenanceJobsScreenState extends ConsumerState<MaintenanceJobsScreen> {

  List get jobs => ref.watch(managerMaintenanceProvider).jobs;
  int get openCount => ref.watch(managerMaintenanceProvider).openCount;
  int get inProgressCount => ref.watch(managerMaintenanceProvider).inProgressCount;
  int get completedCount => ref.watch(managerMaintenanceProvider).completedCount;
  bool get loading => ref.watch(managerMaintenanceProvider).isLoading && jobs.isEmpty;

  Timer? _refreshTimer;
  StreamSubscription? _eventSubscription;

  String selectedFilter = "All";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchJobsRiverpod();
    });

    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchJobsRiverpod();
    });

    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _fetchJobsRiverpod();
    });
  }

  void _fetchJobsRiverpod() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? managerId = prefs.getString("manager_id") ?? prefs.getString("user_id");
    if (managerId != null && managerId.isNotEmpty) {
      ref.read(managerMaintenanceProvider.notifier).fetchJobs(managerId);
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _eventSubscription?.cancel();
    super.dispose();
  }

  /// 🔥 FETCH JOBS
  Future fetchJobs() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? managerId = prefs.getString("manager_id") ?? prefs.getString("user_id");
    if (managerId != null && managerId.isNotEmpty) {
      await ref.read(managerMaintenanceProvider.notifier).refreshJobs(managerId);
    }
  }

  /// ðŸ”¥ FILTER
  List get filteredJobs {

    if (selectedFilter == "All") return jobs;

    if (selectedFilter == "Open") {
      return jobs.where((j) => j["status"] == "open").toList();
    }

    if (selectedFilter == "In Prog") {
      return jobs.where((j) => j["status"] == "in_progress").toList();
    }

    if (selectedFilter == "Done") {
      return jobs.where((j) => j["status"] == "completed" || j["status"] == "resolved").toList();
    }

    return jobs;
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF394965)))
          : Column(
              children: [
                /// TABS
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        tab("All", jobs.length),
                        tab("Open", openCount),
                        tab("In Prog", inProgressCount),
                        tab("Done", completedCount),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                /// LIST
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: fetchJobs,
                    color: const Color(0xFF394965),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(10),
                      children: filteredJobs
                          .map((j) => jobCard(j))
                          .toList(),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  /// TAB
  Widget tab(String label, int count) {

    bool selected = selectedFilter == label;

    return GestureDetector(
      onTap: () {
        setState(() => selectedFilter = label);
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF394965) : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          "$label ($count)",
          style: TextStyle(
            color: selected ? Colors.white : Colors.grey.shade700,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  /// COUNTER BOX
  Widget counterBox(int count, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 6,
              offset: const Offset(0, 3),
            )
          ],
        ),
        child: Column(
          children: [
            Text("$count",
                style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            Text(label,
                style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  /// ðŸ”¥ JOB CARD
  Widget jobCard(Map job) {

    String priority = job["priority"] ?? "";
    String status = job["status"] ?? "";

    Color leftColor = Colors.grey;

    if (priority == "high") leftColor = Colors.red;
    if (priority == "medium") leftColor = Colors.orange;
    if (priority == "low") leftColor = Colors.green;

    String displayStatus = "Open";
    Color statusColor = Colors.orange;

    if (status == "in_progress") {
      displayStatus = "In Prog";
      statusColor = Colors.blue;
    }

    if (status == "completed" || status == "resolved") {
      displayStatus = "Resolved";
      statusColor = Colors.green;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),

      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: leftColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(job["title"],
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
                        chip(displayStatus, statusColor),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.home_work_outlined, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          "Property: ${job["property_title"]}",
                          style: const TextStyle(color: Colors.grey, fontSize: 12, fontFamily: 'Poppins'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.person_outline_rounded, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          "Renter: ${job["renter_name"]}",
                          style: const TextStyle(color: Colors.grey, fontSize: 12, fontFamily: 'Poppins'),
                        ),
                      ],
                    ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      smallChip(job["category"]),
                      const SizedBox(width: 5),
                      smallChip(priority.toUpperCase()),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [

                      /// ðŸ”¥ VENDOR NAME â€” dynamic
                      Row(
                        children: [
                          Icon(
                            job["vendor_name"] != null
                                ? Icons.person
                                : Icons.person_off,
                            size: 14,
                            color: job["vendor_name"] != null
                                ? const Color(0xFF2CA363)
                                : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            job["vendor_name"] != null
                                ? job["vendor_name"]
                                : "No vendor yet",
                            style: TextStyle(
                              color: job["vendor_name"] != null
                                  ? const Color(0xFF2CA363)
                                  : Colors.grey,
                              fontWeight: job["vendor_name"] != null
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),

                      /// ðŸ”¥ FIXED NAVIGATION
                      ElevatedButton(
                        onPressed: () async {

                          var result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => IssueDetailScreen(
                                requestId: job["id"].toString(),
                              ),
                            ),
                          );

                          if (result == true) {
                            fetchJobs();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2CA363),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          "View",
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold),
                        ),
                      )
                    ],
                  )
                ],
              ),
            ),
          )
        ],
      ),
    ),
  );
}

  Widget chip(String text, Color color) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: TextStyle(color: color)),
    );
  }

  Widget smallChip(String text) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }
}
