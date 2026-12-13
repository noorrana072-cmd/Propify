import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:propify/api_constants.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/renter_providers.dart';

class PayRentScreen extends ConsumerStatefulWidget {
  final Function(int)? onTabChange;
  final int? propertyId;
  const PayRentScreen({super.key, this.onTabChange, this.propertyId});

  @override
  ConsumerState<PayRentScreen> createState() => _PayRentScreenState();
}

class _PayRentScreenState extends ConsumerState<PayRentScreen> {
  String selectedMethod = "Card"; // Default method

  bool _isProcessing = false;

  Map<String, dynamic>? get currentDue => ref.watch(renterPaymentsProvider).currentDue;
  List get paymentHistory => ref.watch(renterPaymentsProvider).paymentHistory;
  String? get currentRentAmount => currentDue?["amount"] ?? "0";
  String? get currentDueDate => currentDue?["due_date"] ?? "";
  String? get currentStatus => currentDue?["status"] ?? "";
  bool get loading => _isProcessing || (ref.watch(renterPaymentsProvider).isLoading && currentDue == null && paymentHistory.isEmpty);

  // Colors matching your theme
  static const Color bgDark = Color(0xFFF6F8F9);
  static const Color bgCard = Color(0xFFFFFFFF);
  static const Color accentGreen = Color(0xFF394965);
  static const Color darkGreen = Color(0xFF394965);
  // ignore: unused_field
  static const Color mutedGreen = Color(0xFF4A7A5A);
  static const Color textPrimary = Color(0xFF333D47);
  static const Color textMuted = Color(0xFF7A8B99);
  static const Color redAccent = Color(0xFFE74C3C);
  // ignore: unused_field
  static const Color amberAccent = Color(0xFFF39C12);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchPaymentsRiverpod();
    });
  }

  Future<void> _fetchPaymentsRiverpod() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? userId = prefs.getString('user_id');
    if (userId != null && userId.isNotEmpty) {
      ref.read(renterPaymentsProvider.notifier).fetchPayments(userId, propertyId: widget.propertyId);
    }
  }

  Future<void> fetchPaymentData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? userId = prefs.getString('user_id');
    if (userId != null && userId.isNotEmpty) {
      await ref.read(renterPaymentsProvider.notifier).refreshPayments(userId, propertyId: widget.propertyId);
    }
  }

  String formatPrice(String? amount) {
    if (amount == null) return "PKR 0";
    try {
      return "PKR ${NumberFormat('#,###').format(double.parse(amount))}";
    } catch (e) {
      return "PKR $amount";
    }
  }

  String formatDate(String? date) {
    if (date == null || date.isEmpty) return "No date";
    try {
      DateTime parsedDate = DateTime.parse(date);
      return DateFormat('dd MMM, yyyy').format(parsedDate);
    } catch (e) {
      return date;
    }
  }

  double get _totalPaidAmount {
    double total = 0;
    for (var payment in paymentHistory) {
      if (payment["status"]?.toString().toLowerCase() == "paid") {
        total += double.tryParse(payment["amount"]?.toString() ?? "0") ?? 0;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        backgroundColor: bgDark,
        appBar: widget.onTabChange != null ? null : AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: accentGreen),
          titleSpacing: 0,
          title: Row(
            children: [
              Container(
                width: 36, height: 36,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4)]
                ),
                child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    const Text("Pay Rent",
                      style: TextStyle(color: accentGreen, fontWeight: FontWeight.bold, fontSize: 16),
                      overflow: TextOverflow.ellipsis
                    ),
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
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: accentGreen),
            onPressed: () {
              if (widget.onTabChange != null) {
                widget.onTabChange!(0);
              } else {
                if (Navigator.canPop(context)) Navigator.pop(context);
              }
            },
          ),
        ),
        body: const Center(child: CircularProgressIndicator(color: accentGreen)),
      );
    }

    bool isPaid = currentStatus?.toLowerCase() == "paid";

    return Scaffold(
      backgroundColor: bgDark,
      appBar: widget.onTabChange != null ? null : AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: accentGreen),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 36, height: 36,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white, shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4)]
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  const Text("Pay Rent",
                    style: TextStyle(color: accentGreen, fontWeight: FontWeight.bold, fontSize: 16),
                    overflow: TextOverflow.ellipsis
                  ),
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: accentGreen),
          onPressed: () {
            if (widget.onTabChange != null) {
              widget.onTabChange!(0);
            } else {
              if (Navigator.canPop(context)) Navigator.pop(context);
            }
          },
        ),
      ),
      body: RefreshIndicator(
        color: accentGreen,
        backgroundColor: bgCard,
        onRefresh: fetchPaymentData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Rent Due Card - Premium Navy Theme
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isPaid
                        ? [const Color(0xFF394965), const Color(0xFF212E43)]
                        : [const Color(0xFF212E43), const Color(0xFF394965)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF212E43).withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    )
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "RENT DUE",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                              color: Colors.white70,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          Flexible(
                            child: Text(
                              currentDue?["property_title"] ?? "Property Rent",
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontFamily: 'Poppins',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        formatPrice(currentRentAmount),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "Due: ${formatDate(currentDueDate)}",
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.white70,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isPaid
                              ? const Color(0xFF2CA363).withOpacity(0.2)
                              : const Color(0xFFF15A4A).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isPaid ? const Color(0xFF2CA363) : const Color(0xFFF15A4A),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              currentDue == null ? Icons.info_outline_rounded : (isPaid ? Icons.check_circle_rounded : Icons.warning_rounded),
                              size: 14,
                              color: currentDue == null ? const Color(0xFFF39C12) : (isPaid ? const Color(0xFF2CA363) : const Color(0xFFF15A4A)),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              currentDue == null ? "NO DUE" : (isPaid ? "PAID" : "UNPAID"),
                              style: TextStyle(
                                color: currentDue == null ? const Color(0xFFF39C12) : (isPaid ? const Color(0xFF2CA363) : const Color(0xFFF15A4A)),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Payment Methods Section
              if (currentDue != null && !isPaid) ...[
                const Text(
                  "SELECT PAYMENT METHOD",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: Color(0xFF7A8899),
                    fontFamily: 'Poppins',
                  ),
                ),
                const SizedBox(height: 12),

                // Payment Methods Options
                Column(
                  children: [
                    _buildPaymentMethodCard(
                      icon: Icons.credit_card_rounded,
                      title: "Card",
                      subtitle: "Pay via Credit or Debit Card",
                      iconAsset: "assets/images/bank.jpg",
                    ),
                    const SizedBox(height: 12),
                    _buildPaymentMethodCard(
                      icon: Icons.account_balance_wallet_rounded,
                      title: "JazzCash",
                      subtitle: "Pay via JazzCash Account",
                      iconAsset: "assets/images/jazz.jpg", 
                    ),
                    const SizedBox(height: 12),
                    _buildPaymentMethodCard(
                      icon: Icons.account_balance_wallet_rounded,
                      title: "Easypaisa",
                      subtitle: "Pay via Easypaisa Account",
                      iconAsset: "assets/images/easypaisa.jpg", 
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Pay Now Button - Coral Theme
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      _showPaymentDetailsDialog(selectedMethod);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF15A4A), // Coral
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 4,
                      shadowColor: const Color(0xFFF15A4A).withOpacity(0.4),
                    ),
                    child: const Text(
                      "Continue",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 30),

              // Payment History Header
              const Row(
                children: [
                  Icon(Icons.history_rounded, size: 18, color: Color(0xFF7A8899)),
                  SizedBox(width: 8),
                  Text(
                    "PAYMENT HISTORY",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                      color: Color(0xFF7A8899),
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (paymentHistory.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [const Color(0xFF2CA363).withOpacity(0.1), const Color(0xFF2CA363).withOpacity(0.02)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF2CA363).withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Total Paid amount",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF394965),
                          fontFamily: 'Poppins',
                        ),
                      ),
                      Text(
                        formatPrice(_totalPaidAmount.toString()),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2CA363),
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ),

              if (paymentHistory.isEmpty)
                Container(
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5EFF5)),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF212E43).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))
                    ],
                  ),
                  child: const Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 48,
                          color: Color(0xFFBACBD4),
                        ),
                        SizedBox(height: 12),
                        Text(
                          "No payment history",
                          style: TextStyle(color: Color(0xFF7A8899), fontSize: 14, fontFamily: 'Poppins'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...paymentHistory.map((payment) => _buildHistoryItem(payment)),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethodCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String iconAsset,
  }) {
    bool isSelected = selectedMethod == title;

    return GestureDetector(
      onTap: () => setState(() => selectedMethod = title),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF15A4A).withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFF15A4A) : const Color(0xFFE5EFF5),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFFF15A4A).withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [
                  BoxShadow(
                    color: const Color(0xFF212E43).withOpacity(0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5EFF5)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4)
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  iconAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      icon,
                      color: const Color(0xFF394965),
                      size: 24,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: const Color(0xFF212E43),
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 15,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFF7A8899),
                      fontSize: 12,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Color(0xFFF15A4A),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              )
            else
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFBACBD4), width: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryItem(Map payment) {
    bool isPaid = payment["status"]?.toString().toLowerCase() == "paid";
    String month = payment["month"] ?? "";
    String amount = payment["amount"] ?? "0";
    String paymentDate = payment["payment_date"] ?? "";

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EFF5)),
        boxShadow: [
          BoxShadow(color: const Color(0xFF212E43).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isPaid ? const Color(0xFF2CA363).withOpacity(0.1) : const Color(0xFFF15A4A).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isPaid ? Icons.check_circle_rounded : Icons.warning_rounded,
              color: isPaid ? const Color(0xFF2CA363) : const Color(0xFFF15A4A),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  month,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF212E43),
                    fontFamily: 'Poppins',
                  ),
                ),
                if (payment["property_title"] != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    payment["property_title"],
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFF15A4A),
                      fontFamily: 'Poppins',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 12, color: Color(0xFF7A8899)),
                    const SizedBox(width: 4),
                    Text(
                      formatDate(paymentDate),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF7A8899), fontFamily: 'Poppins'),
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
                formatPrice(amount),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF394965),
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPaid
                      ? const Color(0xFF2CA363).withOpacity(0.12)
                      : const Color(0xFFF15A4A).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isPaid ? "PAID" : "UNPAID",
                  style: TextStyle(
                    color: isPaid ? const Color(0xFF2CA363) : const Color(0xFFF15A4A),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _processLocalPayment(String method, String transactionId) async {
    if (currentDue == null || currentRentAmount == null) return;

    setState(() => _isProcessing = true);

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? userId = prefs.getString('user_id');

      // 1. Simulate a 2-3 seconds processing delay for demo
      await Future.delayed(const Duration(seconds: 2));

      // 2. We use RenterPaymentController for dummy backend saving
      var confirmUrl = Uri.parse("${ApiConstants.apiUrl}renter_pay_rent");
      var confirmResponse = await http.post(
        confirmUrl,
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "renter_id": userId, // we'll use lease_id below
          "lease_id": currentDue!["lease_id"], 
          "amount": currentRentAmount,
          "payment_method": method,
          "transaction_id": transactionId,
          "phone_number": "03000000000", // dummy to pass validation
        }),
      );

      var confirmResult = json.decode(confirmResponse.body);

      if (confirmResult["status"] == true) {
        _showSuccessDialog(
          method: method,
          amount: formatPrice(currentRentAmount),
          transactionId: transactionId,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(confirmResult["message"] ?? 'Payment confirmation failed')));
      }
      await fetchPaymentData();
    } catch (e) {
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _showPaymentDetailsDialog(String method) {
    TextEditingController cardNumberController = TextEditingController();
    TextEditingController expiryController = TextEditingController();
    TextEditingController cvvController = TextEditingController();
    TextEditingController holderController = TextEditingController();
    TextEditingController phoneController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            left: 24, right: 24, top: 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Confirm $method Payment",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF212E43)),
                ),
                const SizedBox(height: 8),
                Text(
                  "Amount: ${formatPrice(currentRentAmount)}",
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFFF15A4A)),
                ),
                const SizedBox(height: 20),

                if (method == "Card") ...[
                  _buildInputField("Card Number", "4242 4242 4242 4242", cardNumberController, keyboardType: TextInputType.number),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _buildInputField("Expiry", "12/30", expiryController)),
                      const SizedBox(width: 16),
                      Expanded(child: _buildInputField("CVV", "123", cvvController, keyboardType: TextInputType.number)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildInputField("Card Holder", "Ali Khan", holderController),
                ] else ...[
                  _buildInputField(
                    "$method Number", 
                    "03XXXXXXXXX", 
                    phoneController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(11),
                    ],
                  ),
                ],
                
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      String trx = "DEMO${100000 + DateTime.now().millisecondsSinceEpoch % 900000}";
                      _processLocalPayment(method, trx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF15A4A),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text("Pay Now", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInputField(
    String label, 
    String hint, 
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF7A8899))),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFBACBD4)),
            filled: true,
            fillColor: const Color(0xFFF6F8F9),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }

  void _showSuccessDialog({
    required String method,
    required String amount,
    String? transactionId,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          elevation: 10,
          child: Padding(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFC8E6C9), width: 3),
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF2E7D32),
                    size: 44,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  "Payment Successful",
                  style: TextStyle(
                    color: Color(0xFF212E43),
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    fontFamily: 'Poppins',
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  "Your rent payment has been processed and recorded successfully.",
                  style: TextStyle(
                    color: Color(0xFF7A8899),
                    fontSize: 13,
                    fontFamily: 'Poppins',
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFBFF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5EFF5)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Payment Method",
                            style: TextStyle(
                              color: Color(0xFF7A8899),
                              fontSize: 12,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            method,
                            style: const TextStyle(
                              color: Color(0xFF212E43),
                              fontSize: 12,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (transactionId != null) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Transaction ID",
                              style: TextStyle(
                                color: Color(0xFF7A8899),
                                fontSize: 12,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              transactionId,
                              style: const TextStyle(
                                color: Color(0xFF212E43),
                                fontSize: 12,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      const Divider(color: Color(0xFFE5EFF5), height: 1),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Amount Paid",
                            style: TextStyle(
                              color: Color(0xFF7A8899),
                              fontSize: 12,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            amount,
                            style: const TextStyle(
                              color: Color(0xFF2E7D32),
                              fontSize: 13,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF394965),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    child: const Text(
                      "Done",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
