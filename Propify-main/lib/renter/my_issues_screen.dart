import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';

class MyIssuesScreen extends StatelessWidget {
  final List issues;
  const MyIssuesScreen({super.key, required this.issues});

  static const Color accent     = Color(0xFF394965); // Primary Navy
  static const Color primary    = Color(0xFF212E43); // Dark Navy
  static const Color bg         = Color(0xFFF4F9FA); // Scandinavian BG
  static const Color textPrimary = Color(0xFF212E43);
  static const Color textMuted  = Color(0xFF7A8899);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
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
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32, height: 32,
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Color(0xFF394965),
                shape: BoxShape.circle,
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  const Text('My Issues', style: TextStyle(color: Color(0xFF212E43), fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Poppins')),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF047857).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF047857).withOpacity(0.3), width: 1),
                    ),
                    child: const Text(
                      "Renter",
                      style: TextStyle(
                        color: Color(0xFF047857),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: issues.isEmpty
          ? _buildEmpty()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: issues.length,
              itemBuilder: (context, index) =>
                  _buildIssueCard(issues[index]),
            ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_outline_rounded,
                size: 44, color: accent),
          ),
          const SizedBox(height: 16),
          const Text(
            'No issues reported',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: textPrimary),
          ),
          const SizedBox(height: 6),
          const Text(
            'All your reported issues will appear here',
            style: TextStyle(color: textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildIssueCard(Map issue) {
    final status = issue['status']?.toString().toLowerCase() ?? 'open';
    final priority = issue['priority']?.toString().toLowerCase() ?? 'low';
    final title = issue['title']?.toString() ?? 'Issue';
    final category = issue['category']?.toString() ?? '';
    final date = issue['created_at']?.toString() ?? issue['date']?.toString() ?? '';

    Color statusColor = const Color(0xFFF59E0B);
    Color statusBg = const Color(0xFFFFF3E0);
    String statusLabel = 'Open';
    IconData statusIcon = Icons.radio_button_unchecked_rounded;

    if (status == 'in_progress') {
      statusColor = accent;
      statusBg = accent.withOpacity(0.1);
      statusLabel = 'In Progress';
      statusIcon = Icons.autorenew_rounded;
    } else if (status == 'completed' || status == 'resolved') {
      statusColor = const Color(0xFF22C55E);
      statusBg = const Color(0xFFEEF3F7);
      statusLabel = 'Resolved';
      statusIcon = Icons.check_circle_rounded;
    } else if (status == 'closed') {
      statusColor = Colors.grey;
      statusBg = Colors.grey.shade100;
      statusLabel = 'Closed';
      statusIcon = Icons.cancel_rounded;
    }


    String formattedDate = '';
    try {
      final dt = DateTime.parse(date).toLocal();
      formattedDate =
          '${dt.day.toString().padLeft(2, '0')} ${_monthName(dt.month)} ${dt.year}';
    } catch (_) {
      formattedDate = date;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 12, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (category.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.category_rounded,
                            size: 12, color: accent),
                      ),
                      const SizedBox(width: 8),
                      Text(category,
                          style: const TextStyle(
                              fontSize: 12, color: textMuted)),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (formattedDate.isNotEmpty)
                      Text(formattedDate,
                          style:
                              const TextStyle(fontSize: 11, color: textMuted)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }
}

