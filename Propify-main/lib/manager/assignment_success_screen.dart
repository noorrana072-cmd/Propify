import 'package:flutter/material.dart';
import 'manager_app_bar_actions.dart'; // âœ… ADDED

class AssignmentSuccessScreen extends StatelessWidget {
  final String vendorName;
  final String issueTitle;

  const AssignmentSuccessScreen({
    super.key,
    required this.vendorName,
    required this.issueTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildManagerAppBar(context, "Assignment Success"),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF394965).withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF394965).withOpacity(0.2), width: 4),
                ),
                child: const Icon(
                  Icons.check_circle,
                  color: Color(0xFF394965),
                  size: 80,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                vendorName,
                style: const TextStyle(
                    color: Color(0xFF394965),
                    fontSize: 20,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                "has been successfully assigned to $issueTitle",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 200,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF394965),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    "Back to Maintenance",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
