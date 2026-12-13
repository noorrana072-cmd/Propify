import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';

// â”€â”€â”€ Color Constants â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const _kNavy = Color(0xFF394965);
const _kCyan = Color(0xFF394965);
const _kBg = Color(0xFFFAFBFF);
const _kCard = Color(0xFFFFFFFF);
const _kDivider = Color(0xFFE5EFF5);
const _kTextHead = Color(0xFF212E43);
const _kTextMuted = Color(0xFF7A8899);
const _kSuccess = Color(0xFF22C55E);
const _kWarning = Color(0xFFF59E0B);

class JobDetailScreen extends StatefulWidget {
  final String assignmentId;
  final String requestId;
  final String title;
  final String priority;
  final String description;
  final String propertyTitle;
  final String propertyAddress;
  final String city;
  final String renterName;
  final String renterPhone;
  final String category;
  final String assignedAt;
  final String vendorId;

  const JobDetailScreen({
    super.key,
    required this.assignmentId,
    required this.requestId,
    required this.title,
    required this.priority,
    required this.description,
    required this.propertyTitle,
    required this.propertyAddress,
    required this.city,
    required this.renterName,
    required this.renterPhone,
    required this.category,
    required this.assignedAt,
    required this.vendorId,
  });

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  bool _isAccepting = false;
  bool _isDeclining = false;

  Future<String> _getVendorId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('vendor_id') ??
        prefs.getInt('vendor_id')?.toString() ??
        widget.vendorId.toString();
  }

  // â”€â”€â”€ ACCEPT â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _acceptJob() async {
    setState(() => _isAccepting = true);
    try {
      final vendorId = await _getVendorId();
      final res = await http
          .post(
            Uri.parse(
              '${ApiConstants.apiUrl}vendor/accept-job',
            ),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: {'assignment_id': widget.assignmentId, 'vendor_id': vendorId},
          )
          .timeout(const Duration(seconds: 30));

      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['status'] == true) {
        _showResultDialog(
          'Job Accepted',
          data['message'] ?? 'Job accepted successfully.',
          true,
        );
      } else {
        _showSnack(data['message'] ?? 'Failed to accept job.');
      }
    } on TimeoutException {
      _showSnack('Server timeout. Try again.');
    } catch (e) {
      _showSnack('Error: $e');
    } finally {
      if (mounted) setState(() => _isAccepting = false);
    }
  }

  // ——— DECLINE ———
  Future<void> _declineJob() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Decline Job',
          style: TextStyle(color: Color(0xFFF15A4A), fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Please provide a reason:',
              style: TextStyle(color: _kTextHead, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              style: const TextStyle(color: _kTextHead, fontFamily: 'Poppins'),
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'e.g. Too far, Busy, etc.',
                hintStyle: TextStyle(color: _kTextMuted.withOpacity(0.5)),
                filled: true,
                fillColor: const Color(0xFFFAFBFF),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5EFF5)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5EFF5)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _kNavy, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: _kTextMuted, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF15A4A),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: const Text('Decline', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _isDeclining = true);
    try {
      final vendorId = await _getVendorId();
      final res = await http
          .post(
            Uri.parse(
              '${ApiConstants.apiUrl}vendor/decline-job',
            ),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: {
              'assignment_id': widget.assignmentId,
              'vendor_id': vendorId,
              'reason': controller.text.trim().isEmpty
                  ? 'Not available'
                  : controller.text.trim(),
            },
          )
          .timeout(const Duration(seconds: 30));

      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['status'] == true) {
        _showResultDialog(
          'Job Declined',
          data['message'] ?? 'Job declined.',
          false,
        );
      } else {
        _showSnack(data['message'] ?? 'Failed to decline job.');
      }
    } catch (e) {
      _showSnack('Error: $e');
    } finally {
      if (mounted) setState(() => _isDeclining = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontFamily: 'Poppins')),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showResultDialog(String title, String msg, bool isSuccess) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle : Icons.cancel,
              color: isSuccess ? _kSuccess : Colors.red,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: isSuccess ? _kNavy : Colors.red,
                fontWeight: FontWeight.bold,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
        content: Text(msg, style: const TextStyle(color: _kTextHead, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context, isSuccess ? 'accepted' : 'declined');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isSuccess ? _kNavy : Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: const Text('OK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
          ),
        ],
      ),
    );
  }

  Color get _priorityColor {
    switch (widget.priority.toLowerCase()) {
      case 'high':
        return const Color(0xFFF15A4A);
      case 'medium':
        return _kWarning;
      default:
        return _kNavy;
    }
  }

  String get _priorityLabel {
    switch (widget.priority.toLowerCase()) {
      case 'high':
        return 'High Priority';
      case 'medium':
        return 'Medium Priority';
      default:
        return 'Low Priority';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title + Priority Badge
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            widget.title,
                            style: const TextStyle(
                              color: _kTextHead,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              height: 1.3,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _priorityColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _priorityLabel,
                            style: TextStyle(
                              color: _priorityColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Category + Assignment ID
                    Row(
                      children: [
                        _chip(widget.category, const Color(0xFFBACBD4).withOpacity(0.2), _kNavy),
                        const SizedBox(width: 8),
                        _chip(
                          'Assignment #${widget.assignmentId}',
                          const Color(0xFFBACBD4).withOpacity(0.2),
                          _kNavy,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Pending Accept Banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _kWarning.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _kWarning.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time_filled_rounded,
                            color: _kWarning,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Pending Accept',
                            style: TextStyle(
                              color: _kWarning,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Assigned: ${widget.assignedAt}',
                            style: TextStyle(
                              color: _kTextMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Property Info Card
                    _infoCard('Property Details', [
                      _infoRow(Icons.home_work_rounded, widget.propertyTitle),
                      _infoRow(
                        Icons.location_on_rounded,
                        widget.propertyAddress,
                      ),
                      _infoRow(Icons.location_city_rounded, widget.city),
                    ]),
                    const SizedBox(height: 16),

                    // Renter Info Card
                    _infoCard('Renter Info', [
                      _infoRow(Icons.person_rounded, widget.renterName),
                      _infoRow(Icons.phone_android_rounded, widget.renterPhone),
                    ]),
                    const SizedBox(height: 16),

                    // Description
                    if (widget.description.isNotEmpty) ...[
                      const Text(
                        'DESCRIPTION',
                        style: TextStyle(
                          color: _kTextHead,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE5EFF5)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF212E43).withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          widget.description,
                          style: TextStyle(
                            color: _kTextHead.withOpacity(0.8),
                            fontSize: 14,
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Poppins',
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ],

                    // Photo / Map placeholders
                    Row(
                      children: [
                        _mediaBtn(Icons.photo_camera_rounded, 'Photo'),
                        const SizedBox(width: 10),
                        _mediaBtn(Icons.map_rounded, 'Map'),
                      ],
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),

            // Accept / Decline buttons
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: const Color(0xFFE5EFF5))),
              ),
              child: Column(
                children: [
                  _bigButton(
                    label: 'Accept Job',
                    color: _kNavy,
                    loading: _isAccepting,
                    onTap: _acceptJob,
                  ),
                  const SizedBox(height: 10),
                  _bigButton(
                    label: 'Decline Job',
                    color: Colors.white,
                    border: const Color(0xFFF15A4A),
                    textColor: const Color(0xFFF15A4A),
                    loading: _isDeclining,
                    onTap: _declineJob,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(20),
        bottomRight: Radius.circular(20),
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF212E43).withOpacity(0.04),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: _kNavy, size: 18),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 36,
          height: 36,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFBACBD4).withOpacity(0.5), width: 1.5),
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
              const Text(
                'Job Detail',
                style: TextStyle(
                  color: _kTextHead,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF00ACC1).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF00ACC1).withOpacity(0.3), width: 1),
                ),
                child: const Text(
                  "Vendor",
                  style: TextStyle(
                    color: Color(0xFF00ACC1),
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

  Widget _chip(String label, Color bg, Color textColor) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: textColor,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        fontFamily: 'Poppins',
      ),
    ),
  );

  Widget _infoCard(String title, List<Widget> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: _kTextHead,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
          fontFamily: 'Poppins',
        ),
      ),
      const SizedBox(height: 8),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5EFF5)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF212E43).withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rows
              .map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: r,
                ),
              )
              .toList(),
        ),
      ),
    ],
  );

  Widget _infoRow(IconData icon, String value) => Row(
    children: [
      Icon(icon, color: _kNavy, size: 18),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          value,
          style: const TextStyle(color: _kTextHead, fontSize: 13, fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
        ),
      ),
    ],
  );

  Widget _mediaBtn(IconData icon, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EFF5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: _kNavy, size: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(color: _kNavy, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
          ),
        ],
      ),
    ),
  );

  Widget _bigButton({
    required String label,
    required Color color,
    Color? border,
    Color textColor = Colors.white,
    required bool loading,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: loading ? null : onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: loading ? color.withOpacity(0.5) : color,
        borderRadius: BorderRadius.circular(12),
        border: border != null ? Border.all(color: border, width: 1.5) : null,
      ),
      alignment: Alignment.center,
      child: loading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.5,
              ),
            )
          : Text(
              label,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 15,
                fontFamily: 'Poppins',
              ),
            ),
    ),
  );
}
