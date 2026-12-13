import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'assignment_success_screen.dart';
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart'; // âœ… ADDED

class ConfirmAssignmentScreen extends StatefulWidget {
  final String requestId;
  final String vendorId;
  final String vendorName;
  final String issueTitle;
  final String property;

  const ConfirmAssignmentScreen({
    super.key,
    required this.requestId,
    required this.vendorId,
    required this.vendorName,
    required this.issueTitle,
    required this.property,
  });

  @override
  State<ConfirmAssignmentScreen> createState() =>
      _ConfirmAssignmentScreenState();
}

class _ConfirmAssignmentScreenState
    extends State<ConfirmAssignmentScreen> {

  bool loading = false;

  /// ðŸ”¥ ASSIGN VENDOR API (FINAL FIXED)
  Future assignVendor() async {

    setState(() => loading = true);

    try {

      /// âœ… GET MANAGER ID
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? managerId = prefs.getString("user_id");

      var url = Uri.parse(
          "${ApiConstants.apiUrl}manager/assign-vendor");

      var response = await http.post(
        url,
        body: {
          "request_id": widget.requestId,
          "vendor_id": widget.vendorId,
          "manager_id": managerId ?? "", // ðŸ”¥ REQUIRED
        },
      );

      debugPrint("ASSIGN RESPONSE: ${response.body}");

      var res = jsonDecode(response.body);

      if (res["status"] == true) {

        /// ðŸ”¥ SUCCESS SCREEN + RETURN TRUE
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => AssignmentSuccessScreen(
              vendorName: res["vendor_name"],
              issueTitle: res["issue_title"],
            ),
          ),
        ).then((_) {
          Navigator.pop(context, true); // ðŸ”¥ IMPORTANT FIX
        });

      } else {

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res["message"] ?? "Failed")),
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

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildManagerAppBar(context, "Confirm Assignment"),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [

            /// ðŸ”¥ ISSUE CARD
            Container(
              width: double.infinity,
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
                  Text("Issue Details",
                      style: TextStyle(color: Colors.grey[500], fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(widget.issueTitle,
                      style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(widget.property,
                      style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                ],
              ),
            ),

            const SizedBox(height: 14),

            /// ðŸ”¥ VENDOR CARD
            Container(
              width: double.infinity,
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
                border: Border.all(color: const Color(0xFF394965).withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Selected Vendor",
                      style: TextStyle(color: const Color(0xFF394965), fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFF394965),
                        child: Text(
                          widget.vendorName[0],
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(widget.vendorName,
                          style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 15,
                              fontWeight: FontWeight.bold)),
                    ],
                  )
                ],
              ),
            ),

            const Spacer(),

            /// ðŸ”¥ BUTTON
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: loading ? null : assignVendor,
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
                        "Confirm Assignment",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
