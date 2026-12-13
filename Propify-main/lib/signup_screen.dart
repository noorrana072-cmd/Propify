import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:propify/api_constants.dart';
import 'login_screen.dart';
import 'otp_verification_screen.dart' as propify_otp;

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> with SingleTickerProviderStateMixin {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  List<String> _selectedRoles = ["renter"];
  bool _loading = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _isEmailValid = false;
  bool _isPassValid = false;
  bool _isConfirmValid = false;
  String _completePhoneNumber = "+92"; // Default for PK

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0.0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.9, curve: Curves.easeOutBack),
    ));
    _scaleAnim = Tween<double>(
      begin: 0.94,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.9, curve: Curves.easeOutBack),
    ));
    _animController.forward();

    _emailCtrl.addListener(() {
      final isValid = RegExp(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$").hasMatch(_emailCtrl.text.trim());
      if (isValid != _isEmailValid) setState(() => _isEmailValid = isValid);
    });

    _passCtrl.addListener(() {
      final isValid = _passCtrl.text.length >= 6;
      if (isValid != _isPassValid) setState(() => _isPassValid = isValid);
      
      final confirmValid = _confirmPassCtrl.text.isNotEmpty && _passCtrl.text == _confirmPassCtrl.text;
      if (confirmValid != _isConfirmValid) setState(() => _isConfirmValid = confirmValid);
    });

    _confirmPassCtrl.addListener(() {
      final confirmValid = _confirmPassCtrl.text.isNotEmpty && _passCtrl.text == _confirmPassCtrl.text;
      if (confirmValid != _isConfirmValid) setState(() => _isConfirmValid = confirmValid);
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text.trim();
    final confirmPass = _confirmPassCtrl.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        pass.isEmpty ||
        _completePhoneNumber.isEmpty) {
      _msg("Please fill all fields", isError: true);
      return;
    }

    if (pass != confirmPass) {
      _msg("Passwords do not match", isError: true);
      return;
    }

    if (_selectedRoles.isEmpty) {
      _msg("Please select at least one role", isError: true);
      return;
    }

    setState(() => _loading = true);
    try {
      final bodyData = {
        "name": name,
        "email": email,
        "password": pass,
        "password_confirmation": confirmPass,
        "phone": _completePhoneNumber,
        "role": _selectedRoles.join(","),
      };

      final res = await http.post(
        Uri.parse("${ApiConstants.apiUrl}register"),
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode(bodyData),
      ).timeout(const Duration(seconds: 60));

      final data = jsonDecode(res.body);

      if (res.statusCode == 200 && data["status"] == true) {
        if (!mounted) return;

        // âœ… Signup successful â†’ always go to Login screen
        // User must login manually after creating an account.
        _msg("Account created successfully! Please sign in.");

        await Future.delayed(const Duration(milliseconds: 800));
        if (!mounted) return;

        // Navigate to OtpVerificationScreen
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => propify_otp.OtpVerificationScreen(email: email)),
          (route) => false,
        );
      } else {
        String errMsg = "Signup failed";
        if (data["errors"] != null && data["errors"] is Map) {
          final errors = data["errors"] as Map;
          if (errors.isNotEmpty) {
            final firstError = errors.values.first;
            if (firstError is List && firstError.isNotEmpty) {
              errMsg = firstError[0].toString();
            }
          }
        } else if (data["message"] != null) {
          errMsg = data["message"];
        }
        
        if (errMsg.toLowerCase().contains("already") || errMsg.toLowerCase().contains("taken")) {
          _showAlreadyRegisteredDialog(email);
        } else {
          _msg(errMsg, isError: true);
        }
      }
    } catch (e) {
      _msg("Network error. Try again.", isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showAlreadyRegisteredDialog(String email) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: Color(0xFF394965)),
            SizedBox(width: 8),
            Text(
              "Account Exists",
              style: TextStyle(
                color: Color(0xFF212E43),
                fontWeight: FontWeight.bold,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
        content: const Text(
          "This email is already registered. If you have not verified your account yet, you can verify your OTP code directly, or go to Login.",
          style: TextStyle(
            color: Color(0xFF212E43),
            fontWeight: FontWeight.w500,
            fontFamily: 'Poppins',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: const Text(
              "Go to Login",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF394965),
                fontFamily: 'Poppins',
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => propify_otp.OtpVerificationScreen(email: email),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF394965),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text(
              "Verify OTP",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _msg(String m, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          m,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color brandNavy = Color(0xFF394965);

    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFBFF),
        elevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF212E43)),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          child: FadeTransition(
            opacity: _fadeAnim,
            child: ScaleTransition(
              scale: _scaleAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFBACBD4).withOpacity(0.5), width: 2),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(50),
                        child: Image.asset(
                          'assets/icons/app_icon.png',
                          height: 90,
                          width: 90,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    const Text(
                      "Welcome to Propify",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF212E43),
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Create an account to get started",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF7A8899),
                        fontFamily: 'Poppins',
                      ),
                    ),
                    
                    const SizedBox(height: 32),
                    
                    _buildTextField(
                      controller: _nameCtrl,
                      hintText: "Your Name",
                    ),
                    const SizedBox(height: 16),
                    
                    _buildTextField(
                      controller: _emailCtrl,
                      hintText: "Email Address",
                      keyboardType: TextInputType.emailAddress,
                      suffixIcon: _isEmailValid
                          ? const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20)
                          : null,
                    ),
                    const SizedBox(height: 16),

                    _buildTextField(
                      controller: _passCtrl,
                      hintText: "Password",
                      obscureText: _obscurePass,
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isPassValid)
                            const Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20),
                            ),
                          IconButton(
                            icon: Icon(
                              _obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: const Color(0xFF7A8899),
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscurePass = !_obscurePass),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    _buildTextField(
                      controller: _confirmPassCtrl,
                      hintText: "Confirm Password",
                      obscureText: _obscureConfirm,
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isConfirmValid)
                            const Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20),
                            ),
                          IconButton(
                            icon: Icon(
                              _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: const Color(0xFF7A8899),
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Phone Number
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5EFF5)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF212E43).withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: IntlPhoneField(
                        controller: _phoneCtrl,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF212E43), fontFamily: 'Poppins', fontSize: 14),
                        dropdownTextStyle: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF212E43), fontFamily: 'Poppins', fontSize: 14),
                        dropdownIcon: const Icon(Icons.arrow_drop_down, color: Color(0xFF212E43)),
                        flagsButtonPadding: const EdgeInsets.only(left: 16),
                        decoration: InputDecoration(
                          hintText: 'Phone Number',
                          hintStyle: TextStyle(color: const Color(0xFF7A8899).withOpacity(0.5), fontSize: 14, fontFamily: 'Poppins'),
                          border: InputBorder.none,
                          counterText: "",
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        ),
                        initialCountryCode: 'PK',
                        onChanged: (phone) {
                          _completePhoneNumber = phone.completeNumber;
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Role Selection (Dropdown style with checkboxes)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5EFF5)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF212E43).withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          title: const Text(
                            "Role Selection",
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF212E43),
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          iconColor: const Color(0xFF212E43),
                          collapsedIconColor: const Color(0xFF212E43),
                          children: [
                            _buildRoleCheckboxTile("Renter", "renter", brandNavy),
                            _buildRoleCheckboxTile("Owner", "owner", brandNavy),
                            _buildRoleCheckboxTile("Manager", "manager", brandNavy),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        color: brandNavy,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: brandNavy.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _loading ? null : _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                "Register Now",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Already a member? ",
                          style: TextStyle(
                            color: Color(0xFF7A8899),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                          ),
                          child: const Text(
                            "Log In",
                            style: TextStyle(
                              color: Color(0xFF394965),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    
                    Text(
                      "By pressing \"Register Now\" I declare that I've read and I\nagree to the Propify App Terms & Conditions.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: const Color(0xFF7A8899).withOpacity(0.8),
                        height: 1.5,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCheckboxTile(String label, String value, Color brandColor) {
    return Theme(
      data: Theme.of(context).copyWith(
        unselectedWidgetColor: const Color(0xFF7A8899).withOpacity(0.5),
      ),
      child: CheckboxListTile(
        title: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
            color: Color(0xFF212E43),
          ),
        ),
        value: _selectedRoles.contains(value),
        activeColor: brandColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (bool? selected) {
          setState(() {
            if (selected == true) {
              _selectedRoles.add(value);
            } else {
              _selectedRoles.remove(value);
            }
          });
        },
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffixIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EFF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF212E43).withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF212E43), fontFamily: 'Poppins', fontSize: 14),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: const Color(0xFF7A8899).withOpacity(0.5), fontSize: 14, fontFamily: 'Poppins'),
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}
