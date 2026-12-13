import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'signup_screen.dart';
import 'admin/admin_screen.dart';
import 'manager/manager_screen.dart';
import 'owner/owner_screen.dart';
import 'renter/renter_screen.dart';
import 'vendor/vendor_screen.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/notification_service.dart';
import 'forgot_password_screen.dart' as propify_forgot_password;
import 'otp_verification_screen.dart' as propify_otp;
import 'main.dart' as propify_front;

import 'package:propify/utils/app_theme.dart';

const kPrimaryColor = AppTheme.primary;
const kAccentColor = AppTheme.primary;
const kBgColor = AppTheme.bg;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _isEmailValid = false;
  bool _isPassValid = false;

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
      final email = _emailCtrl.text.trim();
      final isValid = RegExp(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$").hasMatch(email);
      if (isValid != _isEmailValid) setState(() => _isEmailValid = isValid);
    });

    _passwordCtrl.addListener(() {
      final pass = _passwordCtrl.text;
      final isValid = pass.length >= 6;
      if (isValid != _isPassValid) setState(() => _isPassValid = isValid);
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) return;
    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      _err("Please fill all fields");
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await http.post(
        Uri.parse("${ApiConstants.apiUrl}login"),
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"email": email, "password": pass}),
      ).timeout(const Duration(seconds: 60));
      if (res.statusCode == 429) {
        _err("Too many login attempts. Please wait a few seconds and try again.");
        return;
      }
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data["status"] == true) {
        final user = data["data"] ?? {};
        final id = user["id"]?.toString() ?? "";
        final name = user["name"] ?? "User";
        final uemail = user["email"] ?? email;
        final role = (user["role"] ?? "renter").toString().toLowerCase().trim();
        final phone = user["phone"] ?? "";
        final isSelf = user["is_self_managed"] == true ||
            user["is_self_managed"].toString() == "1" ||
            user["is_self_managed"].toString() == "true";
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString("user_id", id);
        await prefs.setString("username", name);
        await prefs.setString("email", uemail);
        await prefs.setString("phone", phone);
        await prefs.setString("role", role);
        await prefs.setBool("is_self_managed", isSelf);
        await prefs.setString("manager_id", id);

        try {
          final fcmToken = await NotificationService().getToken();
          if (fcmToken != null && fcmToken.isNotEmpty) {
            await http.post(
              Uri.parse("${ApiConstants.apiUrl}save_fcm_token"),
              headers: {
                "Accept": "application/json",
                "Content-Type": "application/json",
              },
              body: jsonEncode({
                "user_id": id,
                "fcm_token": fcmToken,
              }),
            );
          }
        } catch (_) {
        }

        if (!mounted) return;
        
        if (role == 'vendor') {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => VendorScreen(
                username: name,
                email: uemail,
                phone: phone,
                vendorId: id,
              ),
            ),
            (route) => false,
          );
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const propify_front.FrontPage()),
            (route) => false,
          );
        }
      } else {
        String msg = data["message"] ?? "Login failed";
        if (msg.toLowerCase().contains("not verified") || msg.toLowerCase().contains("verify your account")) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => propify_otp.OtpVerificationScreen(email: email)));
          _err("Please verify your account first. An OTP was sent to your email.");
        } else {
          _err(msg);
        }
      }
    } catch (e) {
      _err("Network error. Try again.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _err(String m) => showDialog(
    context: context,
    builder:
        (_) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.error_outline_rounded, color: Color(0xFFF15A4A)),
              SizedBox(width: 8),
              Text(
                "Error",
                style: TextStyle(
                  color: Color(0xFF212E43),
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
          content: Text(
            m,
            style: const TextStyle(
              color: Color(0xFF212E43),
              fontWeight: FontWeight.w500,
              fontFamily: 'Poppins',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "OK",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: kAccentColor,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ],
        ),
  );

  @override
  Widget build(BuildContext context) {
    const Color brandNavy = Color(0xFF394965);

    return Scaffold(
      backgroundColor: kBgColor,
      appBar: AppBar(
        backgroundColor: kBgColor,
        elevation: 0,
        leading: Navigator.canPop(context) 
          ? IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF212E43)),
              onPressed: () => Navigator.pop(context),
            )
          : null,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: ScaleTransition(
                      scale: _scaleAnim,
                      child: SlideTransition(
                        position: _slideAnim,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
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
                            const SizedBox(height: 24),
                            const Text(
                              "Log In to Continue",
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF212E43),
                                fontFamily: 'Poppins',
                              ),
                            ),
                            const SizedBox(height: 32),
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
                              controller: _passwordCtrl,
                              hintText: "Password",
                              obscureText: _obscure,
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
                                      _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                      color: const Color(0xFF7A8899),
                                      size: 20,
                                    ),
                                    onPressed: () => setState(() => _obscure = !_obscure),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () {
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => const propify_forgot_password.ForgotPasswordScreen()));
                                },
                                child: const Text(
                                  "Forgot Password?",
                                  style: TextStyle(
                                    color: Color(0xFFF15A4A),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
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
                                onPressed: _loading ? null : _login,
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
                                        "Log In",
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
                                  "Don't have an account? ",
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
                                    MaterialPageRoute(
                                      builder: (_) => const SignupScreen(),
                                    ),
                                  ),
                                  child: const Text(
                                    "Sign Up",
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
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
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
