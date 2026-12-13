import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

// â”€â”€â”€ Brand Colors (Green/White Theme) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const kNavy = Color(0xFF394965);   // Primary Green
const kCoral = Color(0xFF394965);  // Primary Green
const kTeal = Color(0xFF394965);   // Primary Green
const kBg = Color(0xFFF6F8F9);     // Premium Light Background
const kDanger = Color(0xFFFF4D4F); // For warnings/errors
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class ApplyForRentScreen extends StatefulWidget {
  final String propertyId;
  final String propertyTitle;
  final double propertyPrice;
  final String baseUrl;
  final String? renterId;

  const ApplyForRentScreen({
    super.key,
    required this.propertyId,
    required this.propertyTitle,
    required this.propertyPrice,
    required this.baseUrl,
    this.renterId,
  });

  @override
  State<ApplyForRentScreen> createState() => _ApplyForRentScreenState();
}

class _ApplyForRentScreenState extends State<ApplyForRentScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cnicController = TextEditingController();
  final _occupationController = TextEditingController();
  final _monthlyIncomeController = TextEditingController();
  final _messageController = TextEditingController();
  final _bidController = TextEditingController();
  final _bidReasonController = TextEditingController();

  DateTime? _selectedMoveInDate;
  String? _selectedTenancyDuration;
  String? _selectedFamilySize;
  bool _isSubmitting = false;
  String _renterId = '';
  bool _isLoadingRenterId = true;
  String _completePhoneNumber = "+92";

  final List<String> _tenancyDurations = [
    '6 months',
    '1 year',
    '2 years',
    '3 years',
    '5 years',
    'More than 5 years',
  ];
  final List<String> _familySizes = ['1', '2-4', '5+'];

  @override
  void initState() {
    super.initState();
    _initializeRenterId();
  }

  Future<void> _initializeRenterId() async {
    setState(() => _isLoadingRenterId = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        if (widget.renterId != null && widget.renterId!.isNotEmpty) {
          _renterId = widget.renterId!;
        } else {
          _renterId = prefs.getString('user_id') ?? '';
        }
        _fullNameController.text = prefs.getString('username') ?? '';
        _completePhoneNumber = prefs.getString('phone') ?? '';
        _isLoadingRenterId = false;
      });
      debugPrint('âœ… Renter ID: $_renterId');
      debugPrint('âœ… Renter Name: ${_fullNameController.text}, Phone: $_completePhoneNumber');
    } catch (e) {
      debugPrint('âŒ Error loading renter ID: $e');
      setState(() {
        _renterId = '';
        _isLoadingRenterId = false;
      });
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _cnicController.dispose();
    _occupationController.dispose();
    _monthlyIncomeController.dispose();
    _messageController.dispose();
    _bidController.dispose();
    _bidReasonController.dispose();
    super.dispose();
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedMoveInDate == null) {
      _showSnack('Please select your preferred move-in date', Colors.orange);
      return;
    }
    if (_selectedTenancyDuration == null) {
      _showSnack('Please select tenancy duration', Colors.orange);
      return;
    }
    if (_selectedFamilySize == null) {
      _showSnack('Please select family size', Colors.orange);
      return;
    }
    if (_renterId.isEmpty) {
      _showSnack('User ID not found. Please login again.', Colors.red);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final Map<String, String> requestData = {
        'property_id': widget.propertyId,
        'renter_id': _renterId,
        'full_name': _fullNameController.text.trim(),
        'phone': _completePhoneNumber.trim(),
        'cnic': _cnicController.text.trim(),
        'occupation': _occupationController.text.trim(),
        'employer': '',
        'monthly_income': _monthlyIncomeController.text.trim(),
        'move_in_date': DateFormat('yyyy-MM-dd').format(_selectedMoveInDate!),
        'tenancy_duration': _selectedTenancyDuration!,
        'family_size': _selectedFamilySize!,
        'message': _messageController.text.trim(),
        if (_bidController.text.isNotEmpty) 'bid_amount': _bidController.text.trim(),
        if (_bidReasonController.text.isNotEmpty) 'bid_reason': _bidReasonController.text.trim(),
      };

      final apiUrl = '${widget.baseUrl}api/renter/apply-with-bid';
      debugPrint('ðŸ“¡ Submitting to: $apiUrl');
      debugPrint('ðŸ“¡ Property ID: ${widget.propertyId}');
      debugPrint('ðŸ“¡ Renter ID: $_renterId');

      final response = await http
          .post(Uri.parse(apiUrl), body: requestData)
          .timeout(const Duration(seconds: 10));

      debugPrint('ðŸ“¡ Status: ${response.statusCode}');
      debugPrint('ðŸ“¡ Body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['status'] == true) {
          _showSuccessDialog();
        } else {
          String errorMessage =
              jsonResponse['message'] ??
              jsonResponse['error'] ??
              'Application failed';
          _showSnack(errorMessage, Colors.red);
        }
      } else {
        _showSnack('Server error: ${response.statusCode}', Colors.red);
      }
    } catch (e) {
      debugPrint('âŒ Error: $e');
      _showSnack(
        'Network error: Please check your internet connection',
        Colors.red,
      );
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: kTeal.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: kTeal,
                size: 44,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Application Submitted!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: kNavy,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Your application for ${widget.propertyTitle} has been submitted successfully.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: kNavy.withOpacity(0.05),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'The owner will contact you soon.',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: kNavy,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context, true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: kCoral,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                child: const Text(
                  'OK',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectMoveInDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: kNavy,
            onPrimary: Colors.white,
            onSurface: kNavy,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedMoveInDate = picked);
  }

  String _formatCNIC(String value) {
    value = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (value.length > 13) value = value.substring(0, 13);
    if (value.length > 5)
      value = '${value.substring(0, 5)}-${value.substring(5)}';
    if (value.length > 13)
      value = '${value.substring(0, 13)}-${value.substring(13)}';
    return value;
  }

  // â”€â”€ SHARED WIDGETS â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Widget _sectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: kNavy.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: kNavy),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: kNavy,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecor(
    String label,
    String hint,
    IconData icon, {
    String? prefix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefix,
      labelStyle: const TextStyle(color: Color(0xFF718096), fontSize: 13),
      hintStyle: const TextStyle(color: Color(0xFFB0BEC5), fontSize: 13),
      prefixIcon: Icon(icon, color: kTeal, size: 20),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE8EAF0), width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kTeal, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kCoral, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kCoral, width: 1.8),
      ),
      errorStyle: const TextStyle(color: kCoral, fontSize: 11),
    );
  }

  Widget _card(Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: kNavy.withOpacity(0.06),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );

  // â”€â”€ BUILD â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  @override
  Widget build(BuildContext context) {
    final price = NumberFormat.currency(
      symbol: 'Rs ',
      decimalDigits: 0,
    ).format(widget.propertyPrice);

    if (_isLoadingRenterId) {
      return Scaffold(
        backgroundColor: kBg,
        appBar: _buildAppBar(),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(kCoral),
                strokeWidth: 2.5,
              ),
              SizedBox(height: 20),
              Text(
                'Loading user information...',
                style: TextStyle(color: Color(0xFF718096)),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: kBg,
      appBar: _buildAppBar(),
      body: _isSubmitting
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: kCoral.withOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                    child: const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(kCoral),
                      strokeWidth: 2.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Submitting your application...',
                    style: TextStyle(fontSize: 15, color: Color(0xFF718096)),
                  ),
                ],
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                children: [
                  // â”€â”€ Property Summary â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                  _card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _badge(
                              'Rental Application',
                              kNavy.withOpacity(0.08),
                              kNavy,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.propertyTitle,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: kNavy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: kCoral.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: kCoral.withOpacity(0.2)),
                              ),
                              child: const Text(
                                "Rs",
                                style: TextStyle(
                                  color: kCoral,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              price,
                              style: const TextStyle(
                                fontSize: 20,
                                color: kCoral,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Text(
                              ' / month',
                              style: TextStyle(
                                color: Color(0xFF718096),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const SizedBox(height: 5),
                      ],
                    ),
                  ),

                  // â”€â”€ Personal Information â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                  _card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader(
                          'PERSONAL INFORMATION',
                          Icons.person_outline_rounded,
                        ),

                        TextFormField(
                          controller: _cnicController,
                          keyboardType: TextInputType.number,
                          maxLength: 15,
                          style: const TextStyle(fontSize: 14, color: kNavy),
                          decoration: _fieldDecor(
                            'CNIC Number *',
                            '12345-1234567-1',
                            Icons.credit_card_outlined,
                          ).copyWith(counterText: ''),
                          onChanged: (value) {
                            String formatted = _formatCNIC(value);
                            if (formatted != value) {
                              _cnicController.value = TextEditingValue(
                                text: formatted,
                                selection: TextSelection.collapsed(
                                  offset: formatted.length,
                                ),
                              );
                            }
                          },
                          validator: (v) {
                            if (v == null || v.isEmpty)
                              return 'Please enter your CNIC';
                            if (v.replaceAll(RegExp(r'[^0-9]'), '').length !=
                                13)
                              return 'Please enter a valid 13-digit CNIC';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),

                  // â”€â”€ Employment Details â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                  _card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader(
                          'EMPLOYMENT DETAILS',
                          Icons.work_outline_rounded,
                        ),

                        TextFormField(
                          controller: _occupationController,
                          style: const TextStyle(fontSize: 14, color: kNavy),
                          decoration: _fieldDecor(
                            'Occupation *',
                            'e.g., Software Engineer, Business',
                            Icons.work_outline_rounded,
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Please enter your occupation'
                              : null,
                        ),
                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _monthlyIncomeController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          style: const TextStyle(fontSize: 14, color: kNavy),
                          decoration: _fieldDecor(
                            'Monthly Income (PKR) *',
                            'e.g., 50000',
                            Icons.account_balance_wallet_outlined,
                            prefix: 'Rs ',
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty)
                              return 'Please enter your monthly income';
                            if (double.tryParse(v) == null)
                              return 'Please enter a valid number';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),

                  // â”€â”€ Tenancy Details â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                  _card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader('TENANCY DETAILS', Icons.home_outlined),

                        // Move-in date
                        InkWell(
                          onTap: _selectMoveInDate,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: _fieldDecor(
                              'Preferred Move-in Date *',
                              '',
                              Icons.calendar_today_outlined,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _selectedMoveInDate == null
                                      ? 'Select date'
                                      : DateFormat(
                                          'dd MMMM yyyy',
                                        ).format(_selectedMoveInDate!),
                                  style: TextStyle(
                                    color: _selectedMoveInDate == null
                                        ? const Color(0xFFB0BEC5)
                                        : kNavy,
                                    fontSize: 14,
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_drop_down_rounded,
                                  color: kTeal,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Tenancy duration
                        DropdownButtonFormField<String>(
                          value: _selectedTenancyDuration,
                          style: const TextStyle(fontSize: 14, color: kNavy),
                          dropdownColor: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          decoration: _fieldDecor(
                            'Tenancy Duration *',
                            '',
                            Icons.timeline_outlined,
                          ),
                          items: _tenancyDurations
                              .map(
                                (d) =>
                                    DropdownMenuItem(value: d, child: Text(d)),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedTenancyDuration = v),
                          validator: (v) => v == null
                              ? 'Please select tenancy duration'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // Family size
                        const Text(
                          'Family Size *',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: kNavy,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: _familySizes.map((size) {
                            final selected = _selectedFamilySize == size;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedFamilySize = size),
                                child: Container(
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected ? kNavy : Colors.white,
                                    border: Border.all(
                                      color: selected
                                          ? kNavy
                                          : const Color(0xFFE8EAF0),
                                      width: 1.5,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: Text(
                                      size,
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : const Color(0xFF718096),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        if (_selectedFamilySize == null)
                          const Padding(
                            padding: EdgeInsets.only(top: 6, left: 4),
                            child: Text(
                              'Please select family size',
                              style: TextStyle(fontSize: 11, color: kCoral),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // â”€â”€ Message to Owner â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                  _card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader(
                          'MESSAGE TO OWNER',
                          Icons.message_outlined,
                        ),
                        TextFormField(
                          controller: _messageController,
                          maxLines: 4,
                          style: const TextStyle(fontSize: 14, color: kNavy),
                          decoration: InputDecoration(
                            hintText:
                                'Introduce yourself, tell why you want this property...',
                            hintStyle: const TextStyle(
                              color: Color(0xFFB0BEC5),
                              fontSize: 13,
                            ),
                            filled: true,
                            fillColor: kBg,
                            alignLabelWithHint: true,
                            contentPadding: const EdgeInsets.all(14),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFE8EAF0),
                                width: 1.2,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: kTeal,
                                width: 1.8,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: kCoral,
                                width: 1.2,
                              ),
                            ),
                            errorStyle: const TextStyle(
                              color: kCoral,
                              fontSize: 11,
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Please write a message to the owner'
                              : null,
                        ),
                      ],
                    ),
                  ),

                  // â”€â”€ Optional Bidding Section â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                  _card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader(
                          'OPTIONAL BID',
                          Icons.local_offer_outlined,
                        ),
                        TextFormField(
                          controller: _bidController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(fontSize: 14, color: kNavy),
                          decoration: _fieldDecor(
                            'Your Offered Rent (Optional)',
                            'Less than ${widget.propertyPrice.toStringAsFixed(0)}',
                            Icons.local_offer,
                            prefix: 'Rs ',
                          ),
                          onChanged: (value) {
                            setState(() {}); // Trigger rebuild to show discount
                          },
                        ),
                        if (_bidController.text.isNotEmpty && (int.tryParse(_bidController.text) ?? 0) > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 8),
                            child: Builder(
                              builder: (context) {
                                int bid = int.tryParse(_bidController.text) ?? 0;
                                int discount = widget.propertyPrice.toInt() - bid;
                                double percent = (discount / widget.propertyPrice) * 100;
                                
                                if (discount > 0) {
                                  return Text(
                                    "Discount: Rs $discount (${percent.toStringAsFixed(1)}%)",
                                    style: const TextStyle(color: const Color(0xFF394965), fontWeight: FontWeight.bold),
                                  );
                                } else {
                                  return const Text(
                                    "Bid is higher or equal to original rent",
                                    style: TextStyle(color: Colors.red, fontSize: 12),
                                  );
                                }
                              },
                            ),
                          ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _bidReasonController,
                          maxLines: 2,
                          style: const TextStyle(fontSize: 14, color: kNavy),
                          decoration: _fieldDecor(
                            'Why Lower Bid? (Optional)',
                            'Budget constraint, paying upfront, etc.',
                            Icons.question_answer_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // â”€â”€ Submit Button â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _submitApplication,
                      style:
                          ElevatedButton.styleFrom(
                            backgroundColor: kCoral,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            shadowColor: kCoral.withOpacity(0.4),
                          ).copyWith(
                            elevation: WidgetStateProperty.resolveWith(
                              (s) => s.contains(WidgetState.pressed) ? 0 : 8,
                            ),
                          ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send_rounded, size: 20),
                          SizedBox(width: 10),
                          Text(
                            'Submit Application',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      titleSpacing: 0,
      iconTheme: const IconThemeData(color: kNavy),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: kNavy, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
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
                const Text('Rental Application',
                  style: TextStyle(color: kNavy, fontWeight: FontWeight.bold, fontSize: 16),
                  overflow: TextOverflow.ellipsis
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: kNavy.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: kNavy.withOpacity(0.3), width: 1),
                  ),
                  child: const Text(
                    "Renter",
                    style: TextStyle(
                      color: kNavy,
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
    );
  }

  Widget _badge(String label, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w600),
    ),
  );
}

