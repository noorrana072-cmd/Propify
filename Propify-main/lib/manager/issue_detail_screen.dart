// IssueDetailScreen.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'assign_vendor_screen.dart';
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart'; // âœ… ADDED

class IssueDetailScreen extends StatefulWidget {
  final String requestId;

  const IssueDetailScreen({super.key, required this.requestId});

  @override
  State<IssueDetailScreen> createState() => _IssueDetailScreenState();
}

class _IssueDetailScreenState extends State<IssueDetailScreen> {

  bool loading = true;
  bool btnLoading = false;

  Map data = {};
  List photos = [];

  String selectedStatus = "Open";
  final note = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchDetail();
  }

  /// ðŸ”¥ FETCH DETAIL
  Future fetchDetail() async {

    var url = Uri.parse(
        "${ApiConstants.apiUrl}manager/maintenance-detail?request_id=${widget.requestId}");

    var res = await http.get(url);
    var body = jsonDecode(res.body);

    if (body["status"] == true) {
      setState(() {
        data = body["data"];
        photos = body["photos"];
        selectedStatus = formatStatus(data["status"]);
        loading = false;
      });
    }
  }

  /// STATUS FORMAT
  String formatStatus(String? s) {
    if (s == "open") return "Open";
    if (s == "in_progress") return "In Progress";
    if (s == "completed" || s == "resolved") return "Resolved";
    return "Open";
  }

  /// BACKEND STATUS
  String backendStatus() {
    if (selectedStatus == "Open") return "open";
    if (selectedStatus == "In Progress") return "in_progress";
    if (selectedStatus == "Resolved") return "resolved";
    return "open";
  }

  /// ðŸ”¥ UPDATE STATUS
  Future updateStatus() async {

    setState(() => btnLoading = true);

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? managerId = prefs.getString("user_id");

      var url = Uri.parse(
          "${ApiConstants.apiUrl}manager/maintenance-update-status");

      var response = await http.post(
        url,
        headers: {"Accept": "application/json"},
        body: {
          "request_id": widget.requestId,
          "status": backendStatus(),
          "manager_id": managerId ?? "",
          "manager_note": note.text,
        },
      );

      var res = jsonDecode(response.body);

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(res["message"] ?? "Success")));

        // âœ… Pop with true to refresh list
        if (mounted) {
          Navigator.pop(context, true);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res["message"] ?? "Failed to update")));
      }

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: ${e.toString()}")));
    }

    setState(() => btnLoading = false);
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildManagerAppBar(context, "Issue Detail"),

      body: loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2CA363)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  /// ðŸ”¥ PHOTOS (FIXED)
                  if (photos.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Photos", style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 100,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: photos.map((p) {
                              return Container(
                                margin: const EdgeInsets.only(right: 12),
                                width: 100,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 6,
                                      offset: const Offset(0, 3),
                                    )
                                  ],
                                  image: DecorationImage(
                                    image: NetworkImage(
                                      "${ApiConstants.baseUrl}$p",
                                    ),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),

                  /// ISSUE INFO
                  card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title("Issue Info"),
                      const SizedBox(height: 10),
                      row("Title", data["title"]),
                      row("Category", data["category"]),
                      row("Priority", data["priority"]),
                      row("Status", formatStatus(data["status"])),
                    ],
                  )),

                  const SizedBox(height: 14),

                  /// ðŸ”¥ RENTER + PROPERTY (PHONE FIXED)
                  card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title("Renter & Property"),
                      const SizedBox(height: 10),
                      row("Renter", data["renter_name"]),
                      row("Phone", data["renter_phone"]), // âœ… FIX
                      row("Property", data["property_title"]),
                    ],
                  )),

                  const SizedBox(height: 14),

                  /// ðŸ”¥ VENDOR SECTION
                  card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        title("Vendor Assignment"),
                        const SizedBox(height: 12),

                        if (data["vendor_name"] == null)

                          /// ðŸ”´ NO VENDOR
                          Column(
                            children: [
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: () async {

                                    var result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => AssignVendorScreen(
                                          requestId: widget.requestId,
                                          issueTitle: data["title"] ?? "",
                                          property: data["property_title"] ?? "",
                                        ),
                                      ),
                                    );

                                    if (result == true) {
                                      fetchDetail();
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF394965),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        "Assign Vendor",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 8),

                              Text(
                                "No vendor assigned yet",
                                style: TextStyle(color: Colors.grey[500], fontSize: 12),
                              )
                            ],
                          )

                        else

                          /// ðŸŸ¢ ASSIGNED
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2F9EE),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFF394965).withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: const Color(0xFF394965),
                                  child: Text(
                                    data["vendor_name"][0],
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        data["vendor_name"],
                                        style: const TextStyle(
                                            color: Colors.black87,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "Assigned Vendor",
                                        style: TextStyle(color: Colors.grey[600], fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {

                                    var result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => AssignVendorScreen(
                                          requestId: widget.requestId,
                                          issueTitle: data["title"] ?? "",
                                          property: data["property_title"] ?? "",
                                        ),
                                      ),
                                    );

                                    if (result == true) {
                                      fetchDetail();
                                    }
                                  },
                                  child: const Text("Change â†’", style: TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold)),
                                )
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  /// UPDATE STATUS
                  card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        title("Update Status"),

                        const SizedBox(height: 12),

                        Row(
                          children: ["Open", "In Progress", "Resolved"]
                              .map((s) {

                            bool selected = selectedStatus == s;

                            return Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() => selectedStatus = s);
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(right: 6),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? const Color(0xFF394965)
                                        : Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: selected
                                          ? const Color(0xFF394965)
                                          : Colors.grey.shade300,
                                    ),
                                    boxShadow: selected
                                        ? [
                                            BoxShadow(
                                              color: const Color(0xFF394965).withOpacity(0.15),
                                              blurRadius: 6,
                                              offset: const Offset(0, 3),
                                            )
                                          ]
                                        : null,
                                  ),
                                  child: Center(
                                    child: Text(
                                      s,
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : Colors.grey[700],
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 14),

                        TextField(
                          controller: note,
                          style: const TextStyle(color: Colors.black87, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: "Add notes or update details...",
                            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFF394965), width: 1.5),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Colors.grey.shade300, width: 1.0),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  /// BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: btnLoading ? null : updateStatus,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF394965),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: btnLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "Update Status",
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

  /// UI HELPERS
  Widget card(Widget child) {
    return Container(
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
      child: child,
    );
  }

  Widget title(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: Color(0xFF394965),
        fontSize: 15,
      ),
    );
  }

  Widget row(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.bold, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? "",
              style: const TextStyle(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
