import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart'; // âœ… ADDED

class SendReminderScreen extends StatefulWidget {
  final Map renter;

  const SendReminderScreen({super.key, required this.renter});

  @override
  State<SendReminderScreen> createState() => _SendReminderScreenState();
}

class _SendReminderScreenState extends State<SendReminderScreen> {

  bool loading = false;

  /// ðŸ”¥ SEND REMINDER API (FINAL FIX)
  Future sendReminder() async {

    setState(() => loading = true);

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? managerId = prefs.getString("user_id");

      if (managerId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Manager ID missing")),
        );
        return;
      }

      var url = Uri.parse(
          "${ApiConstants.apiUrl}manager/send-reminder");

      var response = await http.post(
        url,
        body: {
          "lease_id": widget.renter["lease_id"].toString(),
          "renter_id": widget.renter["renter_id"].toString(),
          "manager_id": managerId,
        },
      );

      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      if (response.statusCode == 200) {

        var res = jsonDecode(response.body);

        if (res["status"] == true) {

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res["message"]?.toString() ?? "Success")),
          );

          Navigator.pop(context, true); // ðŸ”¥ refresh trigger

        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res["message"]?.toString() ?? "Failed")),
          );
        }

      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Server Error ${response.statusCode}")),
        );
      }

    } catch (e) {

      debugPrint("ERROR: $e");

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Something went wrong")),
      );
    }

    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {

    String name = widget.renter["renter_name"] ?? "";
    String property = widget.renter["property_title"] ?? "";
    String amount = widget.renter["amount"].toString();
    String due = widget.renter["due_date"] ?? "";

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildManagerAppBar(context, "Send Reminder"),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [

            /// ðŸ”¥ RENTER CARD
            Container(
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
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFF394965),
                    child: Text(
                      name.isNotEmpty ? name[0] : "?",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(property,
                            style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                        const SizedBox(height: 4),
                        Text("PKR $amount Unpaid",
                            style: const TextStyle(color: Color(0xFF9B1C1C), fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 16),

            /// ðŸ”¥ MESSAGE PREVIEW
            Container(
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
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.message_outlined, color: Colors.orange[800], size: 18),
                      const SizedBox(width: 6),
                      Text("Rent Reminder Preview",
                          style: TextStyle(color: Colors.orange[800], fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Text(
                    "Dear $name, your rent of PKR $amount for $property is due. Please pay soon.",
                    style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.4),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            /// ðŸ”¥ MONTH + DUE
            Container(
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Month", style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                      const SizedBox(height: 2),
                      const Text("May 2026", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text("Due Date", style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(due, style: TextStyle(color: Colors.orange[800], fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                ],
              ),
            ),

            const Spacer(),

            /// ðŸ”¥ BUTTON
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: loading ? null : sendReminder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF394965),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "Send Reminder",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 10),

            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel",
                  style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
