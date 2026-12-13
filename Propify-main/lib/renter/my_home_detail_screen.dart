import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'pay_rent_screen.dart';
import 'report_issue_screen.dart';
import 'chat_manager_screen.dart';

class MyHomeDetailScreen extends StatefulWidget {
  final Map<String, dynamic> propertyData;
  const MyHomeDetailScreen({super.key, required this.propertyData});

  @override
  State<MyHomeDetailScreen> createState() => _MyHomeDetailScreenState();
}

class _MyHomeDetailScreenState extends State<MyHomeDetailScreen> {
  static const Color bgDark = Color(0xFFF4F9FA);
  static const Color bgCard = Color(0xFFFFFFFF);
  static const Color accentGreen = Color(0xFF394965);
  static const Color darkGreen = Color(0xFF212E43);
  static const Color mutedGreen = Color(0xFFBACBD4);
  static const Color textPrimary = Color(0xFF212E43);
  static const Color textMuted = Color(0xFF7A8899);
  static const Color redAccent = Color(0xFFF15A4A);
  static const Color amberAccent = Color(0xFFF59E0B);
  static const Color tealAccent = Color(0xFF394965);
  static const Color kSuccess = Color(0xFF2CA363);
  static const Color kWarning = Color(0xFFF15A4A);
  static const Color kSky = Color(0xFF7A8899);
  static const Color kNavy = Color(0xFF212E43);

  String formatPrice(String? amount) {
    if (amount == null) return "Rs 0";
    try {
      return "PKR ${NumberFormat('#,###').format(double.parse(amount))}";
    } catch (e) {
      return "PKR $amount";
    }
  }

  @override
  Widget build(BuildContext context) {
    final property = widget.propertyData;
    final rentDue = property['rent_due'];
    final recentActivity = property['recent_activity'] ?? [];
    String baseUrl = ApiConstants.baseUrl;
    String image = baseUrl + (property["image"] ?? "");

    String status = rentDue?["status"]?.toString().toLowerCase() ?? "";
    bool isPaid = status == "paid";

    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: darkGreen),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          property["title"] ?? "Property Detail",
          style: const TextStyle(
              color: darkGreen, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildPropertyCard(property, image),
          const SizedBox(height: 14),
          if (rentDue != null) _buildRentCard(rentDue, isPaid),
          const SizedBox(height: 14),
          _buildSectionLabel("Quick Actions"),
          const SizedBox(height: 10),
          _buildQuickActions(property),
          const SizedBox(height: 14),
          _buildRecentActivityHeader(),
          const SizedBox(height: 10),
          _buildRecentIssues(recentActivity),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildPropertyCard(Map property, String image) {
    return Container(
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: darkGreen.withOpacity(0.08),
            spreadRadius: 0,
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Stack(
              children: [
                Image.network(
                  image,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 160,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF1A5C3A), Color(0xFF0D3825)],
                      ),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.broken_image_outlined,
                            size: 50, color: Colors.white38),
                        SizedBox(height: 10),
                        Text(
                          "Image not available",
                          style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4ADE80).withOpacity(0.95),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          "Active Lease",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "MY PROPERTY",
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: darkGreen),
                ),
                const SizedBox(height: 6),
                Text(
                  property["title"] ?? "",
                  style: const TextStyle(
                      color: textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  "${property["city"] ?? ""}",
                  style: const TextStyle(color: textMuted, fontSize: 12),
                ),
                const SizedBox(height: 14),
                const Divider(color: Color(0xFF212E43)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildMetaItem("Lease Start", property["lease_start"] ?? ""),
                    _buildMetaItem("Lease End", property["lease_end"] ?? ""),
                    _buildMetaItem(
                        "Monthly",
                        NumberFormat('#,###').format(double.tryParse(
                                property["rent"]?.toString() ?? "0") ??
                            0),
                        isGreen: true),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaItem(String label, String value, {bool isGreen = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: mutedGreen),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: isGreen ? 13 : 12,
              color: isGreen ? accentGreen : textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRentCard(Map rentDue, bool isPaid) {
    final Color accent = isPaid ? accentGreen : redAccent;
    final String statusText = isPaid ? "PAID" : "UNPAID";

    return Container(
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withOpacity(0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("RENT DUE",
                      style: TextStyle(fontSize: 10, color: textMuted)),
                  const SizedBox(height: 6),
                  Text(
                    formatPrice(rentDue["amount"]?.toString()),
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: accent),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                statusText,
                style: TextStyle(color: accent, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(Map property) {
    return Row(
      children: [
        _buildActionBtn(
          icon: Icons.credit_card_rounded,
          label: "Pay Rent",
          iconColor: accentGreen,
          bgColor: darkGreen.withOpacity(0.5),
          cardColor: bgCard,
          textColor: textMuted,
          onTap: () {
            int propertyId = int.tryParse(property["id"].toString()) ?? 0;
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => PayRentScreen(propertyId: propertyId)),
            );
          },
        ),
        const SizedBox(width: 10),
        _buildActionBtn(
          icon: Icons.warning_amber_rounded,
          label: "Report Issue",
          iconColor: amberAccent,
          bgColor: amberAccent.withOpacity(0.2),
          cardColor: bgCard,
          textColor: textMuted,
          onTap: () async {
            SharedPreferences prefs = await SharedPreferences.getInstance();
            int renterId = int.tryParse(prefs.getString('user_id') ?? "0") ?? 0;
            int propertyId = int.tryParse(property["id"].toString()) ?? 0;
            if (!mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ReportIssueScreen(
                    renterId: renterId, propertyId: propertyId),
              ),
            );
          },
        ),
        const SizedBox(width: 10),
        _buildActionBtn(
          icon: Icons.chat_bubble_outline_rounded,
          label: "Chat Mgr",
          iconColor: tealAccent,
          bgColor: tealAccent.withOpacity(0.2),
          cardColor: bgCard,
          textColor: textMuted,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ChatManagerScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildActionBtn({
    required IconData icon,
    required String label,
    required Color iconColor,
    required Color bgColor,
    required VoidCallback onTap,
    Color cardColor = bgCard,
    Color textColor = textMuted,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: darkGreen.withOpacity(0.06),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                    fontSize: 10, fontWeight: FontWeight.w600, color: textColor),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 4),
      child: Text(
        label,
        style: const TextStyle(
            fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary),
      ),
    );
  }

  Widget _buildRecentActivityHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildSectionLabel("Recent Activity"),
      ],
    );
  }

  IconData _typeIcon(String type) {
    if (type.contains('maintenance')) return Icons.build;
    if (type.contains('rent')) return Icons.receipt_long;
    return Icons.notifications;
  }

  Color _typeColor(String type) {
    if (type.contains('rent')) return kSuccess;
    if (type.contains('maintenance')) return kWarning;
    return kSky;
  }

  Widget _buildRecentIssues(List recentActivity) {
    if (recentActivity.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: mutedGreen.withOpacity(0.3)),
        ),
        child: const Center(
          child: Text(
            "No recent activity to show",
            style: TextStyle(color: textMuted, fontSize: 13),
          ),
        ),
      );
    }
    return Column(
      children: recentActivity.map((item) {
        final type = (item['type'] ?? '').toString().toLowerCase();
        final title = (item['title'] ?? '').toString();
        final rawDate = (item['date'] ?? '').toString();
        DateTime? parsedDate;
        try {
          parsedDate = DateTime.parse(rawDate);
        } catch (e) {
          parsedDate = null;
        }
        final dateStr = parsedDate != null
            ? DateFormat('MMM dd, yyyy').format(parsedDate)
            : rawDate;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bgCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: mutedGreen.withOpacity(0.2)),
            boxShadow: [
              BoxShadow(
                color: darkGreen.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              )
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _typeColor(type).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(_typeIcon(type), color: _typeColor(type), size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                            fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(dateStr,
                        style: const TextStyle(color: textMuted, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
