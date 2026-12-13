import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'owner_app_bar_actions.dart';
import 'owner_bottom_nav.dart';
import 'package:lottie/lottie.dart';
import 'package:propify/utils/badge_helper.dart';
import '../providers/owner_providers.dart';

class RentalApplicationsScreen extends ConsumerStatefulWidget {
  const RentalApplicationsScreen({super.key});

  @override
  ConsumerState<RentalApplicationsScreen> createState() =>
      _RentalApplicationsScreenState();
}

class _RentalApplicationsScreenState
    extends ConsumerState<RentalApplicationsScreen> {
  String selectedFilter = "All";
  String ownerId = "";

  final String baseUrl = "${ApiConstants.baseUrl}";

  static const List<String> _months = [
    "Jan","Feb","Mar","Apr","May","Jun",
    "Jul","Aug","Sep","Oct","Nov","Dec"
  ];

  @override
  void initState() {
    super.initState();
    _loadOwnerIdAndFetch();
    BadgeHelper.clearNotificationsByType(role: 'owner', type: 'application');
  }

  Future<void> _loadOwnerIdAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    ownerId = prefs.getString("user_id") ?? "";
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ownerApplicationsProvider.notifier).fetchApplications();
    });
  }

  // Filter and count are now handled in build() using provider state


  // ─── APPROVE APPLICATION ───────────────────────────────────────────────────
  Future<void> approveApplication(String applicationId) async {
    // Optimistically update UI
    ref.read(ownerApplicationsProvider.notifier).updateApplicationStatusLocal(applicationId, 'approved');
    try {
      var response = await Dio().post(
        "${baseUrl}api/owner_applications_approve",
        data: {"application_id": applicationId},
        options: Options(
          headers: {"Accept": "application/json"},
          contentType: "application/x-www-form-urlencoded",
        ),
      );

      if (!mounted) return;
      if (response.data["status"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Application Approved!"),
            backgroundColor: Colors.green,
          ),
        );
        // Refresh from server to confirm
        ref.read(ownerApplicationsProvider.notifier).fetchApplications();
      } else {
        // Revert optimistic update
        ref.read(ownerApplicationsProvider.notifier).updateApplicationStatusLocal(applicationId, 'pending');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response.data["message"] ?? "Approval failed")),
        );
      }
    } catch (e) {
      ref.read(ownerApplicationsProvider.notifier).updateApplicationStatusLocal(applicationId, 'pending');
      debugPrint("APPROVE ERROR: $e");
    }
  }

  // ─── REJECT APPLICATION ────────────────────────────────────────────────────
  Future<void> rejectApplication(String applicationId) async {
    // Optimistically update UI
    ref.read(ownerApplicationsProvider.notifier).updateApplicationStatusLocal(applicationId, 'rejected');
    try {
      var response = await Dio().post(
        "${baseUrl}api/owner_reject_application",
        data: {"application_id": applicationId},
        options: Options(
          headers: {"Accept": "application/json"},
          contentType: "application/x-www-form-urlencoded",
        ),
      );

      if (!mounted) return;
      if (response.data["status"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Application Rejected!"),
            backgroundColor: Colors.red,
          ),
        );
        ref.read(ownerApplicationsProvider.notifier).fetchApplications();
      } else {
        ref.read(ownerApplicationsProvider.notifier).updateApplicationStatusLocal(applicationId, 'pending');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response.data["message"] ?? "Rejection failed")),
        );
      }
    } catch (e) {
      ref.read(ownerApplicationsProvider.notifier).updateApplicationStatusLocal(applicationId, 'pending');
      debugPrint("REJECT ERROR: $e");
    }
  }

  // ─── CONFIRM REJECT POPUP ──────────────────────────────────────────────────
  void confirmReject(String applicationId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Reject Application"),
        content: const Text("Do you really want to reject this application?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              rejectApplication(applicationId);
            },
            child: const Text("Yes, Reject"),
          ),
        ],
      ),
    );
  }

  // filterChip replaced by _filterChipWidget in build()


  // ─── APPLICATION CARD ─────────────────────────────────────────────────────
  Widget applicationCard(Map application) {
    final String appId = application["id"]?.toString() ?? "";

    final String renterName = application["renter_name"]?.toString() ??
        application["name"]?.toString() ??
        "Unknown";

    final String propertyName = application["property_title"]?.toString() ??
        application["property_name"]?.toString() ??
        "";

    final String appliedDate = application["created_at"]?.toString() ??
        application["applied_date"]?.toString() ??
        "";

    // ── Single source of truth for button visibility
    final String status = application["status"]?.toString() ?? "pending";

    final String bidAmount = application["bid_amount"]?.toString() ?? "";
    final String bidReason = application["bid_reason"]?.toString() ?? "";

    // ── Format date
    String formattedDate = "";
    try {
      if (appliedDate.isNotEmpty) {
        final DateTime dt = DateTime.parse(appliedDate);
        int hour = dt.hour;
        final String amPm = hour >= 12 ? 'PM' : 'AM';
        hour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
        final String minute = dt.minute.toString().padLeft(2, '0');
        formattedDate =
            "Applied ${_months[dt.month - 1]} ${dt.day} at $hour:$minute $amPm";
      }
    } catch (_) {
      formattedDate = appliedDate;
    }

    // ── Status colour
    Color statusColor = Colors.orange;
    if (status.toLowerCase() == "approved") statusColor = Colors.green;
    if (status.toLowerCase() == "rejected") statusColor = Colors.red;

    // ── Show action buttons ONLY when status is pending
    final bool showActions = status.toLowerCase() == "pending";

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [

          // ── Top row: avatar | name + property + date | status badge
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFF394965).withOpacity(0.2),
                child: Text(
                  renterName.isNotEmpty ? renterName[0].toUpperCase() : "R",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF394965),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(renterName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    if (propertyName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(propertyName,
                          style: TextStyle(
                              color: Colors.grey[800],
                              fontWeight: FontWeight.w500,
                              fontSize: 13)),
                    ],
                    if (formattedDate.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(formattedDate,
                          style: TextStyle(
                              color: Colors.grey[500], fontSize: 11)),
                    ],
                  ],
                ),
              ),
              // Status badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  status[0].toUpperCase() + status.substring(1),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          // ── Bid info row (display only — does NOT affect buttons)
          if (bidAmount.isNotEmpty && bidAmount != "null") ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_offer,
                          color: Colors.orange, size: 16),
                      const SizedBox(width: 6),
                      Text("Renter Bid: Rs $bidAmount",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange)),
                    ],
                  ),
                  if (bidReason.isNotEmpty && bidReason != "null") ...[
                    const SizedBox(height: 4),
                    Text("Reason: $bidReason",
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade800)),
                  ],
                ],
              ),
            ),
          ],

          // ── Action buttons — visible ONLY when status == pending
          if (showActions) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => approveApplication(appId),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF212E43),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text("Approve"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => confirmReject(appId),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text("Reject"),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(ownerApplicationsProvider);
    final allApplications = appState.applications;

    // Apply filter from provider state
    List displayedApplications;
    if (selectedFilter == "All") {
      displayedApplications = allApplications;
    } else {
      displayedApplications = allApplications
          .where((a) => a["status"]?.toString().toLowerCase() == selectedFilter.toLowerCase())
          .toList();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildOwnerAppBar(context, "Applications"),
      body: appState.isLoading && allApplications.isEmpty
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF394965)))
          : Column(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChipWidget("All", allApplications.length),
                        _filterChipWidget("Pending", allApplications.where((a) => a["status"]?.toString().toLowerCase() == "pending").length),
                        _filterChipWidget("Approved", allApplications.where((a) => a["status"]?.toString().toLowerCase() == "approved").length),
                        _filterChipWidget("Rejected", allApplications.where((a) => a["status"]?.toString().toLowerCase() == "rejected").length),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: displayedApplications.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Lottie.asset('assets/Home.json', width: 120, height: 120, repeat: false),
                              const SizedBox(height: 16),
                              const Text("No applications found", style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => ref.read(ownerApplicationsProvider.notifier).fetchApplications(),
                          color: const Color(0xFF212E43),
                          child: ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: displayedApplications.length,
                            itemBuilder: (context, index) => applicationCard(displayedApplications[index]),
                          ),
                        ),
                ),
              ],
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const OwnerFloatingActionButton(),
      bottomNavigationBar: const OwnerBottomNavBar(currentIndex: 1),
    );
  }

  Widget _filterChipWidget(String label, int count) {
    bool isSelected = selectedFilter == label;
    Color chipColor = Colors.grey;
    if (label == "All") chipColor = const Color(0xFF394965);
    if (label == "Pending") chipColor = Colors.orange;
    if (label == "Approved") chipColor = Colors.green;
    if (label == "Rejected") chipColor = Colors.red;

    return GestureDetector(
      onTap: () => setState(() => selectedFilter = label),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? chipColor : chipColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: chipColor),
        ),
        child: Text(
          "$label ($count)",
          style: TextStyle(
            color: isSelected ? Colors.white : chipColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
