import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart'; // âœ… ADDED

class MarkRentPaidScreen extends StatefulWidget {
  final Map renter;

  const MarkRentPaidScreen({super.key, required this.renter});

  @override
  State<MarkRentPaidScreen> createState() => _MarkRentPaidScreenState();
}

class _MarkRentPaidScreenState extends State<MarkRentPaidScreen> {

  final amount = TextEditingController();
  final reference = TextEditingController();
  final dateController = TextEditingController(); // âœ… NEW

  String selectedMethod = "Cash";
  final methods = ["Cash", "Bank", "JazzCash", "EasyPaisa"];

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    amount.text = widget.renter["amount"].toString();
    dateController.text = DateTime.now().toString().substring(0, 10); // âœ… NEW
  }

  /// ðŸ”¥ FINAL FIXED API
  Future markPaid() async {

    setState(() => isLoading = true);

    try {

      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? managerId = prefs.getString("user_id");

      var url = Uri.parse(
          "${ApiConstants.apiUrl}manager/mark-paid");

      var response = await http.post(
        url,
        headers: {
          "Accept": "application/json",
        },
        body: {
          "lease_id": widget.renter["lease_id"].toString(),
          "renter_id": widget.renter["renter_id"].toString(),
          "manager_id": managerId ?? "",
          "amount": amount.text,
          "payment_date": dateController.text, // âœ… FIXED
          "payment_method": selectedMethod.toLowerCase(),
          "reference": reference.text,
        },
      );

      debugPrint("RAW RESPONSE: ${response.body}");

      var res;
      try {
        res = jsonDecode(response.body);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Server error")),
        );
        setState(() => isLoading = false);
        return;
      }

      if (res["status"] == true) {

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res["message"]?.toString() ?? "Success")),
        );

        Navigator.pop(context, true);
      }
      else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res["message"]?.toString() ?? "Failed")),
        );
      }

    } catch (e) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Something went wrong")),
      );
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildManagerAppBar(context, "Mark Rent Paid"),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [

            _input(
              "Renter",
              "${widget.renter["renter_name"]} - ${widget.renter["property_title"]}",
              readOnly: true,
            ),

            const SizedBox(height: 14),

            _input("Amount (PKR)", "", controller: amount, isNumber: true),

            const SizedBox(height: 14),

            /// âœ… DATE PICKER FIXED
            _input(
              "Payment Date",
              "",
              controller: dateController,
              readOnly: true,
              onTap: () async {
                DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: Color(0xFF394965),
                          onPrimary: Colors.white,
                          onSurface: Color(0xFF394965),
                        ),
                      ),
                      child: child!,
                    );
                  },
                );

                if (picked != null) {
                  dateController.text =
                      "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                }
              },
            ),

            const SizedBox(height: 16),

            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Paid Payment Method",
                style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),

            const SizedBox(height: 8),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: methods.map((m) {
                bool isSelected = selectedMethod == m;
                String logoAsset = "assets/images/bank.jpg";
                IconData iconFallback = Icons.account_balance_rounded;

                if (m == "JazzCash") {
                  logoAsset = "assets/images/jazz.jpg";
                  iconFallback = Icons.phone_android_rounded;
                } else if (m == "EasyPaisa") {
                  logoAsset = "assets/images/easypaisa.jpg";
                  iconFallback = Icons.phone_iphone_rounded;
                } else if (m == "Cash") {
                  iconFallback = Icons.payments_rounded;
                }

                return GestureDetector(
                  onTap: () {
                    setState(() => selectedMethod = m);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    width: (MediaQuery.of(context).size.width - 42) / 2, // 2 items per row
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF394965).withOpacity(0.05) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF394965) : Colors.grey.shade300,
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: const Color(0xFF394965).withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              )
                            ]
                          : [],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE5EFF5)),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4)
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: m == "Cash"
                                ? Icon(iconFallback, color: const Color(0xFF394965), size: 22)
                                : Image.asset(
                                    logoAsset,
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Icon(iconFallback, color: const Color(0xFF394965), size: 22);
                                    },
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            m,
                            style: TextStyle(
                              color: const Color(0xFF212E43),
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                              fontSize: 13,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                        if (isSelected)
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Color(0xFF394965),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            _input("Reference (optional)", "", controller: reference),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isLoading ? null : markPaid,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF394965),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "Confirm Payment",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _input(
    String label,
    String hint, {
    TextEditingController? controller,
    bool readOnly = false,
    VoidCallback? onTap, // âœ… NEW
    bool isNumber = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap, // âœ… NEW
          keyboardType: isNumber ? TextInputType.number : null,
          inputFormatters: isNumber ? [FilteringTextInputFormatter.digitsOnly] : null,
          style: const TextStyle(color: Colors.black87, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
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
    );
  }
}
