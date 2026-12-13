import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart'; // ✅ ADDED
import 'package:propify/utils/app_event_bus.dart';

class OnboardRenterScreen extends StatefulWidget {
  final String propertyId;
  final String? image;
  final Map? renterData; // âœ… Added

  const OnboardRenterScreen({
    super.key,
    required this.propertyId,
    this.image,
    this.renterData,
  });

  @override
  State<OnboardRenterScreen> createState() => _OnboardRenterScreenState();
}

class _OnboardRenterScreenState extends State<OnboardRenterScreen> {

  Map data = {};
  bool loading = true;

  final start = TextEditingController();
  final end = TextEditingController();
  final rent = TextEditingController();
  final deposit = TextEditingController();
  final notes = TextEditingController();
  final renterSearchController = TextEditingController();

  List<dynamic> approvedApplications = [];
  Map? selectedRenter;
  int selectedDay = 5;

  @override
  void initState() {
    super.initState();

    // ✅ Pre-select renter immediately if passed from previous screen
    if (widget.renterData != null && widget.renterData!.isNotEmpty) {
      data = widget.renterData!;
      selectedRenter = widget.renterData;
      if (rent.text.isEmpty && data["rent_amount"] != null) {
        rent.text = data["rent_amount"].toString();
      }
      if (deposit.text.isEmpty && data["security_deposit"] != null) {
        deposit.text = data["security_deposit"].toString();
      }
    }

    fetchData();
  }

  /// DATE PICKER
  Future pickDate(TextEditingController controller) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      String formatted =
          "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      controller.text = formatted;
    }
  }

  /// FETCH DATA
  Future fetchData() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String currentUserId = prefs.getString("user_id") ?? "";

      // 1. Fetch Approved Applications for this property
      // Try both owner_id and manager_id to cast a wide net
      var appsUrl = Uri.parse(
        "${ApiConstants.apiUrl}owner_applications?property_id=${widget.propertyId}&owner_id=$currentUserId",
      );
      var appsResponse = await http.get(appsUrl);
      var appsRes = jsonDecode(appsResponse.body);

      if (appsRes["status"] == true && appsRes["data"] != null) {
        final fetched = (appsRes["data"] as List)
            .where((a) =>
                a["status"]?.toString().toLowerCase() == "approved")
            .toList();
        if (mounted && fetched.isNotEmpty) {
          setState(() => approvedApplications = fetched);
        }
      }

      // 2. Fetch specific onboard data if exists
      var url = Uri.parse(
        "${ApiConstants.apiUrl}manager_onboard_renter?property_id=${widget.propertyId}",
      );
      var response = await http.get(url);
      var res = jsonDecode(response.body);

      if (res["status"] == "success" || res["status"] == true) {
        if (res["data"] != null) {
          Map? fetchedData;
          if (res["data"] is List && res["data"].isNotEmpty) {
            fetchedData = res["data"][0];
          } else if (res["data"] is Map && res["data"].isNotEmpty) {
            fetchedData = res["data"];
          }

          if (fetchedData != null && mounted) {
            setState(() {
              data = fetchedData!;
              selectedRenter = fetchedData;
              if (rent.text.isEmpty && data["rent_amount"] != null) {
                rent.text = data["rent_amount"].toString();
              }
              if (deposit.text.isEmpty && data["security_deposit"] != null) {
                deposit.text = data["security_deposit"].toString();
              }
            });
          }
        }
      }

      // 3. Fallback: use passed renterData if still no renter selected
      if ((selectedRenter == null) &&
          widget.renterData != null &&
          widget.renterData!.isNotEmpty) {
        if (mounted) {
          setState(() {
            data = widget.renterData!;
            selectedRenter = widget.renterData;
            if (rent.text.isEmpty && data["rent_amount"] != null) {
              rent.text = data["rent_amount"].toString();
            }
          });
        }
      }

      // 4. Auto-select first approved application if still no renter
      if (selectedRenter == null && approvedApplications.isNotEmpty) {
        if (mounted) {
          setState(() {
            selectedRenter = approvedApplications[0];
            data = approvedApplications[0];
          });
        }
      }

    } catch (e) {
      debugPrint("Error fetching onboard renter data: $e");
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  void _showRenterPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFEEF3F5),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Select Approved Renter", 
                style: TextStyle(color: Color(0xFF394965), fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              if (approvedApplications.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text("No approved applications found for this property.", 
                    style: TextStyle(color: Colors.grey)),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: approvedApplications.length,
                    itemBuilder: (context, index) {
                      var app = approvedApplications[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF394965),
                            child: Text(app["renter_name"]?[0] ?? "U", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                          title: Text(app["renter_name"] ?? "Unknown", 
                            style: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold)),
                          subtitle: Text(app["phone"] ?? "No phone", style: TextStyle(color: Colors.grey[600])),
                          onTap: () {
                            setState(() {
                              selectedRenter = app;
                              data = app;
                              
                              // âœ… Pre-fill rent and deposit from selected application/property
                              if (app["rent_amount"] != null) {
                                rent.text = app["rent_amount"].toString();
                              }
                              if (app["security_deposit"] != null) {
                                deposit.text = app["security_deposit"].toString();
                              }
                            });
                            Navigator.pop(context);
                          },
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  /// IMAGE FIX
  String imageUrl(String path){
    if(path.startsWith("http")){
      return path;
    }
    return "${ApiConstants.baseUrl}$path";
  }

  /// ðŸ”¥ ACTIVATE LEASE (AUTO REFRESH ADDED)
  /// ðŸ”¥ ACTIVATE LEASE (FIXED MISSING RENT FIELD)
  Future activateLease() async {
    if (loading) return;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? managerId = prefs.getString("manager_id");
    
    // Fallback to user_id if manager_id is missing (common for self-managed owners)
    if (managerId == null || managerId.isEmpty) {
      managerId = prefs.getString("user_id");
    }

    String propertyId = data["property_id"]?.toString() ?? widget.propertyId;
    
    // Improved Renter ID extraction with multiple fallbacks
    String renterId = data["renter_id"]?.toString() ?? 
                     data["renter_user_id"]?.toString() ??
                     data["user_id"]?.toString() ?? 
                     data["id"]?.toString() ?? "";

    if (start.text.isEmpty || end.text.isEmpty || rent.text.isEmpty || deposit.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all required fields (*)")),
      );
      return;
    }

    if (renterId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Renter information missing. Cannot activate.")),
      );
      return;
    }

    if (managerId == null || managerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Session error: Manager ID missing. Please re-login.")),
      );
      return;
    }

    if (rent.text.isEmpty || deposit.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter rent and security deposit")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      var url = Uri.parse("${ApiConstants.apiUrl}manager_activate_lease");

      // We send multiple variations of the same fields to ensure it works 
      // with whatever column names the backend database is using.
      var body = {
        "property_id": propertyId,
        "renter_id": renterId,
        "manager_id": managerId,
        "lease_start": start.text,
        "lease_end": end.text,
        
        // Rent field variations
        "rent": rent.text,
        "rent_amount": rent.text,
        "amount": rent.text,
        "monthly_rent": rent.text,

        // Deposit field variations
        "security_deposit": deposit.text,
        "deposit": deposit.text,

        // Due Day variations
        "due_day": selectedDay.toString(),
        "rent_due_day": selectedDay.toString(),
        "due_date_day": selectedDay.toString(),

        // Notes variations
        "notes": notes.text,
        "special_notes": notes.text,
        "description": notes.text,
      };

      debugPrint("Activating Lease with body: $body");

      var response = await http.post(
        url,
        body: body,
      );

      debugPrint("Activate Lease Response Code: ${response.statusCode}");
      debugPrint("Activate Lease Response Body: ${response.body}");
      
      dynamic res;
      try {
        res = jsonDecode(response.body);
      } catch (e) {
        throw "Server returned an invalid response. Please check backend logs.";
      }

      if (res["status"] == "success" || res["status"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Lease Activated Successfully"),
            backgroundColor: Color(0xFF394965),
          ),
        );

        // Fire event to refresh the properties screen
        AppEventBus().fire(AppEvent("general"));

        if (mounted) {
          Navigator.pop(context);
          Navigator.pop(context);
        }
      } else {
        String msg = "";
        if (res["message"] is Map) {
          // Format validation errors (e.g. {"email": ["Invalid"], "phone": ["Too short"]})
          msg = res["message"].values.map((e) => e is List ? e.join(", ") : e.toString()).join("\n");
        } else {
          msg = res["message"]?.toString() ?? res.toString();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed: $msg"),
            backgroundColor: Colors.red,
          ),
        );
        // Still refresh to see if state changed on backend
        await fetchData();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildManagerAppBar(context, "Renter Onboarding"),

      body: loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF394965)))
          : SingleChildScrollView(

        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            /// PROPERTY CARD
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

                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey[300],
                      image: widget.image != null
                          ? DecorationImage(
                        image: NetworkImage(
                          imageUrl(widget.image!),
                        ),
                        fit: BoxFit.cover,
                      )
                          : null,
                    ),
                    child: widget.image == null
                        ? const Icon(Icons.home, color: Color(0xFF394965), size: 28)
                        : null,
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data["title"] ?? data["property_title"] ?? "Property Info",
                          style: const TextStyle(
                            color: Color(0xFF394965),
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Owner: ${data["name"] ?? data["owner_name"] ?? ""}",
                          style: TextStyle(color: Colors.grey[600], fontSize: 13),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 20),

            /// RENTER INFO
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("RENTER DETAILS",
                        style: TextStyle(color: Color(0xFF394965), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
                      if (approvedApplications.length > 1)
                        TextButton.icon(
                          onPressed: _showRenterPicker,
                          icon: const Icon(Icons.swap_horiz, size: 16, color: Color(0xFF394965)),
                          label: const Text("Change", style: TextStyle(color: Color(0xFF394965), fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  const Divider(color: Colors.grey, height: 24, thickness: 0.5),
                  if (selectedRenter == null)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Text("No Renter Selected âš ï¸\nPlease pick a renter to continue.", 
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF9B1C1C), fontWeight: FontWeight.bold)),
                      ),
                    )
                  else ...[ 
                    rowItem("Name",  data["renter_name"]  ?? data["full_name"]  ?? data["name"]  ?? "Not Found"),
                    const SizedBox(height: 10),
                    rowItem("Phone", data["renter_phone"] ?? data["renter_contact_phone"] ?? data["phone"] ?? "---"),
                    const SizedBox(height: 10),
                    rowItem("Email", data["renter_email"] ?? data["email"] ?? "---"),
                    const SizedBox(height: 10),
                    rowItem("CNIC",  data["renter_cnic"]  ?? data["cnic"]  ?? "---"),
                  ],
                  if (selectedRenter == null && approvedApplications.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: _showRenterPicker,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF394965),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text("Select Renter from Approved Apps", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text("LEASE TERMS",
                style: TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 15)),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(child: input("Lease Start Date *", start, isDate: true)),
                const SizedBox(width: 12),
                Expanded(child: input("Lease End Date *", end, isDate: true)),
              ],
            ),

            const SizedBox(height: 12),

            input("Monthly Rent (PKR) *", rent, isNumber: true),
            const SizedBox(height: 12),
            input("Security Deposit (PKR) *", deposit, isNumber: true),

            const SizedBox(height: 24),

            const Text("PAYMENT SETTINGS",
                style: TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 15)),

            const SizedBox(height: 8),

            Text("Rent Due Day of Month",
                style: TextStyle(color: Colors.grey[600], fontSize: 13)),

            const SizedBox(height: 12),

            Row(
              children: [1, 5, 10, 15].map((day){
                bool isSelected = selectedDay == day;
                return Expanded(
                  child: GestureDetector(
                    onTap: (){
                      setState(() {
                        selectedDay = day;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF394965)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF394965) : Colors.grey.shade300,
                        ),
                        boxShadow: isSelected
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
                        child: Text("$day",
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.grey[700],
                              fontWeight: FontWeight.bold,
                            )),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            input("Special Conditions / Notes", notes, lines: 3),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF394965),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: activateLease,
                child: const Text(
                  "Activate Lease",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget input(String label, TextEditingController c,
      {int lines = 1, bool isDate = false, bool isNumber = false}){

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        Text(label,
            style: TextStyle(color: Colors.grey[700], fontSize: 13, fontWeight: FontWeight.bold)),

        const SizedBox(height: 6),

        TextField(
          controller: c,
          readOnly: isDate,
          onTap: isDate ? () => pickDate(c) : null,
          maxLines: lines,
          keyboardType: isNumber ? TextInputType.number : null,
          inputFormatters: isNumber ? [FilteringTextInputFormatter.digitsOnly] : null,
          style: const TextStyle(color: Colors.black87, fontSize: 14),
          decoration: InputDecoration(
            hintText: isDate ? "Select Date" : "Enter value",
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            suffixIcon: isDate
                ? Icon(Icons.calendar_today, color: Colors.grey[600], size: 18)
                : null,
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
    );
  }

  Widget rowItem(String label, dynamic value){
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(
            "$label:",
            style: TextStyle(color: Colors.grey[500], fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: Text(
            value?.toString() ?? "",
            style: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
