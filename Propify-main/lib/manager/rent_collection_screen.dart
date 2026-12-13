import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'mark_rent_paid_screen.dart';
import 'send_reminder_screen.dart'; // âœ… ADD THIS
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart'; // âœ… ADDED
import '../utils/api_cache_helper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/manager_providers.dart';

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

class RentCollectionScreen extends ConsumerStatefulWidget {
  final String propertyId;

  const RentCollectionScreen({super.key, required this.propertyId});

  @override
  ConsumerState<RentCollectionScreen> createState() =>
      _RentCollectionScreenState();
}

class _RentCollectionScreenState extends ConsumerState<RentCollectionScreen> {

  String selectedFilter = "All";

  Map get summary => ref.watch(managerRentProvider).summary;
  List get renters => ref.watch(managerRentProvider).renters;
  Map get counts => ref.watch(managerRentProvider).counts;
  bool get loading => ref.watch(managerRentProvider).isLoading && renters.isEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchRentDataRiverpod();
    });
  }

  void _fetchRentDataRiverpod() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? managerId = prefs.getString("user_id");
    if (managerId != null && managerId.isNotEmpty) {
      ref.read(managerRentProvider.notifier).fetchRentData(managerId);
    }
  }

  /// 🔥 FETCH API
  Future fetchRentData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? managerId = prefs.getString("user_id");
    if (managerId != null && managerId.isNotEmpty) {
      await ref.read(managerRentProvider.notifier).refreshRentData(managerId);
    }
  }

  /// ðŸ”¥ FILTER
  List get filteredRenters {
    if (selectedFilter == "Unpaid") {
      return renters
          .where((r) =>
              r["payment_status"] == "unpaid" ||
              r["payment_status"] == "partial")
          .toList();
    }
    return renters;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: loading
          ? const Center(child: CircularProgressIndicator(color: _kCyan))
          : RefreshIndicator(
              onRefresh: fetchRentData,
              color: _kCyan,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                  /// ðŸ”¥ FILTER
                  Row(
                    children: [
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedFilter =
                                selectedFilter == "Unpaid"
                                    ? "All"
                                    : "Unpaid";
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_kNavy, _kCyan],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: _kNavy.withOpacity(0.2),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              )
                            ],
                          ),
                          child: Text(
                            "Unpaid (${counts["unpaid"] ?? 0})",
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  /// ðŸ”¥ SUMMARY
                  Row(
                    children: [
                      _summaryBox(
                          "PKR ${summary["collected"] ?? 0}",
                          "Collected",
                          _kSuccess.withOpacity(0.1),
                          _kSuccess),
                      const SizedBox(width: 8),
                      _summaryBox(
                          "PKR ${summary["pending"] ?? 0}",
                          "Pending",
                          Colors.red.withOpacity(0.1),
                          Colors.red),
                      const SizedBox(width: 8),
                      _summaryBox(
                          "PKR ${summary["total"] ?? 0}",
                          "Total",
                          _kNavy.withOpacity(0.1),
                          _kNavy),
                    ],
                  ),

                  const SizedBox(height: 20),

                  /// ðŸ”¥ RENTERS LIST
                  ...filteredRenters
                      .map((r) => _buildRenterCard(r))
                      .toList(),
                ],
              ),
            ),
          ),
    );
  }

  Widget _summaryBox(
      String value, String label, Color bgColor, Color textColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: textColor.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 3),
            )
          ],
          border: Border.all(color: textColor.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
            const SizedBox(height: 4),
            Text(label,
                style:
                    TextStyle(color: textColor.withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  /// ðŸ”¥ RENTER CARD
  Widget _buildRenterCard(Map renter) {

    String status = renter["payment_status"] ?? "";
    bool isPaid = status == "paid";

    Color statusColor = Colors.red;
    if (status == "partial") statusColor = _kWarning;
    if (status == "paid") statusColor = _kSuccess;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
        border: Border.all(color: _kDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// ðŸ”¥ TOP INFO
          Row(
            children: [
              CircleAvatar(
                backgroundColor: _kNavy,
                child: Text(
                  renter["renter_name"] != null
                      ? renter["renter_name"][0]
                      : "?",
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      renter["renter_name"] ?? "",
                      style: const TextStyle(
                          color: _kTextHead,
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
                    Text(
                      "${renter["property_title"]} - PKR ${renter["amount"]} - Due ${renter["due_date"]}",
                      style: const TextStyle(
                          color: _kTextMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withOpacity(0.5)),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),

          /// ðŸ”¥ BUTTONS
          if (!isPaid) ...[
            const SizedBox(height: 12),
            Row(
              children: [

                /// MARK PAID
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {

                      var result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MarkRentPaidScreen(
                            renter: renter,
                          ),
                        ),
                      );

                      if (result == true) {
                        fetchRentData(); // ðŸ”¥ AUTO REFRESH
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _kNavy,
                      side: const BorderSide(color: _kNavy),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text("Mark Paid"),
                  ),
                ),

                const SizedBox(width: 10),

                /// SEND REMINDER
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {

                      var result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SendReminderScreen(
                            renter: renter,
                          ),
                        ),
                      );

                      if (result == true) {
                        fetchRentData(); // ðŸ”¥ AUTO REFRESH
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kCyan,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text("Send Reminder"),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}


