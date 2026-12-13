import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'onboard_renter_screen.dart';
import 'rent_collection_screen.dart'; // âœ… ADD THIS IMPORT
import 'property_rent_report_screen.dart'; // âœ… RENT REPORT
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart'; // âœ… ADDED

class PropertyDetailScreen extends StatefulWidget {
  final String propertyId;

  const PropertyDetailScreen({super.key, required this.propertyId});

  @override
  State<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends State<PropertyDetailScreen> {
  Map property = {};
  Map owner = {};
  Map renter = {};
  Map rentStatus = {};
  Map rentSummary = {};
  List rentHistory = [];
  List maintenance = [];
  bool loading = true;
  bool showFullHistory = false;

  @override
  void initState() {
    super.initState();
    fetchDetails();
  }

  Future fetchDetails() async {
    var url = Uri.parse(
        "${ApiConstants.apiUrl}manager_property_details?property_id=${widget.propertyId}");
    var response = await http.get(url);
    if (response.statusCode == 200) {
      var data = jsonDecode(response.body);
      setState(() {
        property = data["property"] ?? {};
        owner = data["owner"] ?? {};
        renter = data["renter"] ?? {};
        rentStatus = data["rent_status"] ?? {};
        rentSummary = data["rent_summary"] ?? {};
        rentHistory = data["rent_history"] ?? [];
        maintenance = data["maintenance_history"] ?? [];
        loading = false;
      });
    }
  }

  String _formatAmount(dynamic val) {
    if (val == null) return "0";
    double amount = 0;
    if (val is int) amount = val.toDouble();
    else if (val is double) amount = val;
    else if (val is String) amount = double.tryParse(val) ?? 0;
    
    String formatted = amount.toStringAsFixed(0);
    final parts = <String>[];
    for (int i = formatted.length; i > 0; i -= 3) {
      int start = (i - 3 < 0) ? 0 : i - 3;
      parts.insert(0, formatted.substring(start, i));
    }
    return parts.join(",");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildManagerAppBar(context, "Property Detail"),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2CA363)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// IMAGE
                  Container(
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ],
                      image: property["primary_image"] != null
                          ? DecorationImage(
                              image: NetworkImage(property["primary_image"]),
                              fit: BoxFit.cover,
                            )
                          : null,
                      color: Colors.grey[350],
                    ),
                    child: property["primary_image"] == null
                        ? Center(child: Text("No Property Photo Available", style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold)))
                        : null,
                  ),

                  const SizedBox(height: 16),

                  /// TITLE
                  Text(
                    property["title"] ?? "",
                    style: const TextStyle(
                        color: Color(0xFF394965),
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, color: Colors.grey[600], size: 16),
                      const SizedBox(width: 4),
                      Text(
                        "${property["city"]}",
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  /// STATS
                  Row(
                    children: [
                      box("${property["rooms"]}", "Bedrooms", Icons.king_bed_outlined),
                      const SizedBox(width: 10),
                      box("${property["bathrooms"]}", "Bathrooms", Icons.bathtub_outlined),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      box("PKR ${property["rent_amount"]}", "PKR/mo", Icons.payments_outlined),
                      const SizedBox(width: 10),
                      box("${property["area_sqft"]} sqft", "Area Size", Icons.square_foot_outlined),
                    ],
                  ),

                  const SizedBox(height: 24),

                  /// OWNER
                  sectionTitle("Owner Info"),
                  infoCard(
                    owner["name"] ?? "",
                    owner["phone"] ?? "",
                    "Owner",
                    const Color(0xFF2CA363),
                  ),

                  const SizedBox(height: 20),

                  /// RENTER
                  sectionTitle("Current Renter"),
                  renter.isNotEmpty
                      ? infoCard(
                          renter["name"] ?? "",
                          "Lease: ${renter["lease_start"]} - ${renter["lease_end"]}",
                          renter["lease_status"]?.toString().toUpperCase() ?? "",
                          const Color(0xFF107C41),
                        )
                      : Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Center(
                            child: Text(
                              "No renter currently onboarded",
                              style: TextStyle(color: Colors.grey[500], fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),

                  const SizedBox(height: 20),

                  /// RENT STATUS
                  sectionTitle("Rent Status"),
                  rentCard(),

                  const SizedBox(height: 20),

                  /// ðŸ’° TOTAL PAID SUMMARY

                  /// VIEW FULL RENT REPORT
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PropertyRentReportScreen(
                              propertyId: widget.propertyId,
                              propertyInfo: property,
                              summary: rentSummary,
                              renterData: renter,
                              payments: rentHistory,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.assessment_outlined, size: 20),
                      label: const Text("View Full Rent Report", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF394965),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// MAINTENANCE
                  sectionTitle("Maintenance History"),
                  const SizedBox(height: 8),
                  if (maintenance.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Center(
                        child: Text(
                          "No maintenance requests",
                          style: TextStyle(color: Colors.grey[500], fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        children: maintenance.map((item) {
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            title: Text(item["title"],
                                style: const TextStyle(color: Color(0xFF2CA363), fontWeight: FontWeight.bold, fontSize: 14)),
                            subtitle: Text(item["date"], style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                            trailing: statusBadge(item["status"]),
                          );
                        }).toList(),
                      ),
                    ),

                  const SizedBox(height: 28),

                  /// BUTTONS
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => OnboardRenterScreen(
                                    propertyId: widget.propertyId,
                                    image: property["primary_image"],
                                    renterData: renter, // âœ… PASS RENTER INFO
                                  ),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF394965), width: 1.5),
                              foregroundColor: const Color(0xFF394965),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text("Onboard Renter", style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              /// âœ… NAVIGATE TO RENT COLLECTION SCREEN
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RentCollectionScreen(
                                    propertyId: widget.propertyId,
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF394965),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            child: const Text("Collect Rent", style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget box(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 6,
              offset: const Offset(0, 3),
            )
          ],
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF394965), size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 14)),
                  Text(label,
                      style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style:
            const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 15),
      ),
    );
  }

  Widget infoCard(String name, String subtitle, String tag, Color color) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF394965),
            child: Text(name.isNotEmpty ? name[0] : "?", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child:
                Text(tag, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget rentCard() {
    if (rentStatus.isEmpty) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Center(
          child: Text(
            "No rent history available",
            style: TextStyle(color: Colors.grey[500], fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    // Calculate time remaining
    String dueDateStr = rentStatus["due_date"] ?? "";
    DateTime? dueDate;
    Duration remaining = Duration.zero;
    if (dueDateStr.isNotEmpty) {
      try {
        dueDate = DateTime.parse(dueDateStr);
        remaining = dueDate.difference(DateTime.now());
      } catch (e) {
        // Handle parse error
      }
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rentStatus["month"] ?? "",
                      style: const TextStyle(color: Color(0xFF2CA363), fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text("Due Date: $dueDateStr",
                      style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("PKR ${rentStatus["amount"]}",
                      style: const TextStyle(color: Color(0xFF9B1C1C), fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 6),
                  statusBadge(rentStatus["status"]),
                ],
              )
            ],
          ),
          if (dueDate != null) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: Color(0xFFEEEEEE)),
            ),
            Row(
              children: [
                Icon(
                  remaining.isNegative ? Icons.warning_amber_rounded : Icons.timer_outlined,
                  color: remaining.isNegative ? Colors.red : Colors.orange[800],
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  remaining.isNegative 
                      ? "Overdue by ${remaining.inDays.abs()} days"
                      : "Rent due in: ${remaining.inDays}d ${remaining.inHours.remainder(24)}h",
                  style: TextStyle(
                    color: remaining.isNegative ? Colors.red : Colors.orange[800],
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ]
        ],
      ),
    );
  }

  Widget statusBadge(String? status) {
    Color color = Colors.grey;
    if (status == "paid") color = const Color(0xFF107C41);
    if (status == "unpaid") color = const Color(0xFF9B1C1C);
    if (status == "in_progress") color = Colors.orange[800]!;
    if (status == "resolved") color = const Color(0xFF107C41);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        border: Border.all(color: color.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text((status ?? "").toUpperCase(),
          style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  /// ðŸ’° RENT COLLECTION SUMMARY CARD
  Widget _buildRentSummaryCard() {
    double totalPaid = 0;
    int monthsPaid = 0;
    int monthsUnpaid = 0;

    if (rentSummary.isNotEmpty) {
      totalPaid = (rentSummary["total_paid"] is num)
          ? (rentSummary["total_paid"] as num).toDouble()
          : double.tryParse(rentSummary["total_paid"]?.toString() ?? "0") ?? 0;
      monthsPaid = (rentSummary["months_paid"] is num)
          ? (rentSummary["months_paid"] as num).toInt()
          : int.tryParse(rentSummary["months_paid"]?.toString() ?? "0") ?? 0;
      monthsUnpaid = (rentSummary["months_unpaid"] is num)
          ? (rentSummary["months_unpaid"] as num).toInt()
          : int.tryParse(rentSummary["months_unpaid"]?.toString() ?? "0") ?? 0;
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF107C41), Color(0xFF2CA363)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF107C41).withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Total Collected",
                    style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "PKR ${_formatAmount(totalPaid)}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 1,
            color: Colors.white.withOpacity(0.2),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _summaryStatItem(
                  Icons.check_circle_outline,
                  "$monthsPaid",
                  "Months Paid",
                  Colors.white,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withOpacity(0.2),
              ),
              Expanded(
                child: _summaryStatItem(
                  Icons.warning_amber_outlined,
                  "$monthsUnpaid",
                  "Months Unpaid",
                  Colors.amber[200]!,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withOpacity(0.2),
              ),
              Expanded(
                child: _summaryStatItem(
                  Icons.calendar_month_outlined,
                  "${monthsPaid + monthsUnpaid}",
                  "Total Months",
                  Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryStatItem(IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 10, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  /// ðŸ“‹ PAYMENT HISTORY SECTION
  Widget _buildPaymentHistorySection() {
    if (rentHistory.isEmpty) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Icon(Icons.receipt_long_outlined, color: Colors.grey[400], size: 40),
            const SizedBox(height: 8),
            Text(
              "No payment history yet",
              style: TextStyle(color: Colors.grey[500], fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    int itemsToShow = showFullHistory ? rentHistory.length : (rentHistory.length > 5 ? 5 : rentHistory.length);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          /// HEADER
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FAF4),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                const Icon(Icons.history, color: Color(0xFF2CA363), size: 18),
                const SizedBox(width: 8),
                Text(
                  "${rentHistory.length} Payment Records",
                  style: const TextStyle(
                    color: Color(0xFF2CA363),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2CA363).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "PKR ${_formatAmount(rentSummary["total_paid"])}",
                    style: const TextStyle(
                      color: Color(0xFF107C41),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          /// TIMELINE ITEMS
          ...List.generate(itemsToShow, (index) {
            var payment = rentHistory[index];
            bool isPaid = payment["status"] == "paid";
            bool isLast = index == itemsToShow - 1;

            return _buildTimelineItem(
              month: payment["month"]?.toString() ?? "Unknown",
              date: payment["payment_date"]?.toString() ?? "",
              amount: payment["amount"],
              status: payment["status"]?.toString() ?? "unpaid",
              method: payment["payment_method"]?.toString() ?? "N/A",
              isPaid: isPaid,
              isLast: isLast,
            );
          }),

          /// SHOW MORE / SHOW LESS BUTTON
          if (rentHistory.length > 5)
            GestureDetector(
              onTap: () {
                setState(() {
                  showFullHistory = !showFullHistory;
                });
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FA),
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      showFullHistory ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: const Color(0xFF2CA363),
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      showFullHistory ? "Show Less" : "Show All ${rentHistory.length} Records",
                      style: const TextStyle(
                        color: Color(0xFF2CA363),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// ðŸŽ¨ TIMELINE ITEM
  Widget _buildTimelineItem({
    required String month,
    required String date,
    required dynamic amount,
    required String status,
    required String method,
    required bool isPaid,
    required bool isLast,
  }) {
    Color dotColor = isPaid ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
    IconData dotIcon = isPaid ? Icons.check : Icons.close;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// TIMELINE DOT + LINE
          SizedBox(
            width: 48,
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: dotColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: dotColor, width: 2),
                  ),
                  child: Icon(dotIcon, color: dotColor, size: 14),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Colors.grey.shade200,
                    ),
                  ),
              ],
            ),
          ),

          /// CONTENT
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                border: Border(bottom: isLast ? BorderSide.none : BorderSide(color: Colors.grey.shade100)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          month,
                          style: TextStyle(
                            color: isPaid ? const Color(0xFF2CA363) : Colors.red[700],
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(Icons.calendar_today_outlined, size: 11, color: Colors.grey[500]),
                            const SizedBox(width: 4),
                            Text(
                              date,
                              style: TextStyle(color: Colors.grey[500], fontSize: 11),
                            ),
                            const SizedBox(width: 10),
                            Icon(Icons.payment_outlined, size: 11, color: Colors.grey[500]),
                            const SizedBox(width: 4),
                            Text(
                              method.toUpperCase(),
                              style: TextStyle(color: Colors.grey[500], fontSize: 10, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "PKR ${_formatAmount(amount)}",
                        style: TextStyle(
                          color: isPaid ? const Color(0xFF107C41) : const Color(0xFF9B1C1C),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      statusBadge(status),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
