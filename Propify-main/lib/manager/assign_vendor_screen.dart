import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'confirm_assignment_screen.dart';
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart'; // âœ… ADDED

class AssignVendorScreen extends StatefulWidget {
  final String requestId;
  final String issueTitle;
  final String property;

  const AssignVendorScreen({
    super.key,
    required this.requestId,
    required this.issueTitle,
    required this.property,
  });

  @override
  State<AssignVendorScreen> createState() => _AssignVendorScreenState();
}

class _AssignVendorScreenState extends State<AssignVendorScreen> {

  List vendors = [];
  List filteredVendors = [];
  bool loading = true;

  TextEditingController search = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchVendors();
  }

  /// ðŸ”¥ GET VENDORS API
  Future fetchVendors() async {

    var url = Uri.parse(
        "${ApiConstants.apiUrl}manager/vendors");

    var res = await http.get(url);
    var body = jsonDecode(res.body);

    if (body["status"] == true) {

      setState(() {
        vendors = body["vendors"];
        filteredVendors = vendors;
        loading = false;
      });
    }
  }

  /// ðŸ” SEARCH
  void filter(String value) {
    setState(() {
      filteredVendors = vendors
          .where((v) =>
              v["name"].toLowerCase().contains(value.toLowerCase()))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildManagerAppBar(context, "Assign Vendor"),

      body: loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF394965)))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [

                  /// ðŸ”¥ ISSUE CARD
                  Container(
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

                        const CircleAvatar(
                          backgroundColor: Color(0xFF394965),
                          child: Icon(Icons.build, color: Colors.white),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [

                              Text(
                                widget.issueTitle,
                                style: const TextStyle(
                                    color: Colors.black87,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.property,
                                style: TextStyle(
                                    color: Colors.grey[600], fontSize: 13),
                              ),
                            ],
                          ),
                        ),

                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDE8E8),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFF9B1C1C).withOpacity(0.3)),
                          ),
                          child: const Text(
                            "High",
                            style: TextStyle(color: Color(0xFF9B1C1C), fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        )
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  /// ðŸ” SEARCH
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(50),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2CA363).withOpacity(0.10),
                          spreadRadius: 0,
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: search,
                      onChanged: filter,
                      style: const TextStyle(color: Color(0xFF394965), fontSize: 14),
                      decoration: InputDecoration(
                        hintText: "Search vendor...",
                        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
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

                  const SizedBox(height: 14),

                  /// ðŸ”¥ LIST
                  Expanded(
                    child: ListView(
                      children: filteredVendors
                          .map((v) => vendorCard(v))
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// ðŸ”¥ VENDOR CARD
  Widget vendorCard(Map v) {

    bool available = v["available"] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
        border: Border.all(
          color: available ? const Color(0xFF107C41).withOpacity(0.4) : Colors.grey.shade200,
        ),
      ),

      child: Row(
        children: [

          CircleAvatar(
            backgroundColor: const Color(0xFF394965),
            child: Text(
              v["name"][0],
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Text(
                  v["name"],
                  style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 15,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  "Active: ${v["active_jobs"]}  |  Completed: ${v["completed_jobs"]}",
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  available ? "Available" : "Busy",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: available ? const Color(0xFF107C41) : Colors.orange[800],
                  ),
                ),
              ],
            ),
          ),

          /// ðŸ”¥ UPDATED BUTTON (NOW GOES TO CONFIRM SCREEN)
          ElevatedButton(
            onPressed: available
                ? () async {

                    var confirm = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ConfirmAssignmentScreen(
                          requestId: widget.requestId,
                          vendorId: v["vendor_id"],
                          vendorName: v["name"],
                          issueTitle: widget.issueTitle,
                          property: widget.property,
                        ),
                      ),
                    );

                    if (confirm == true) {
                      Navigator.pop(context, true); // ðŸ”¥ back to issue
                    }
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  available ? const Color(0xFF394965) : Colors.grey[400],
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              "Assign",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          )
        ],
      ),
    );
  }
}
