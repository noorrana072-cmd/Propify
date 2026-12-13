import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:propify/api_constants.dart';
import 'login_screen.dart';
import 'main.dart' as propify_front;
import 'widgets/app_guide_popup.dart';

class UnifiedProfileScreen extends StatefulWidget {
  final String username;
  final String email;
  final String phone;

  const UnifiedProfileScreen({
    super.key,
    required this.username,
    required this.email,
    required this.phone,
  });

  @override
  State<UnifiedProfileScreen> createState() => _UnifiedProfileScreenState();
}

class _UnifiedProfileScreenState extends State<UnifiedProfileScreen> {
  File? _profileImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadSavedImage();
  }

  /// Load saved profile image path from SharedPreferences
  Future<void> _loadSavedImage() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString("user_id") ?? "0";
    final path = prefs.getString('unified_profile_image_path_$userId');
    if (path != null && File(path).existsSync()) {
      setState(() {
        _profileImage = File(path);
      });
    }
  }

  /// Show bottom sheet to pick image source
  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                "Profile Photo",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF394965),
                child: Icon(Icons.camera_alt, color: Colors.white, size: 20),
              ),
              title: const Text("Take a Photo"),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF394965),
                child: Icon(Icons.photo_library, color: Colors.white, size: 20),
              ),
              title: const Text("Choose from Gallery"),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            if (_profileImage != null)
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.red,
                  child: Icon(Icons.delete, color: Colors.white, size: 20),
                ),
                title: const Text("Remove Photo",
                    style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(context);
                  final prefs = await SharedPreferences.getInstance();
                  final userId = prefs.getString("user_id") ?? "0";
                  await prefs.remove('unified_profile_image_path_$userId');
                  setState(() {
                    _profileImage = null;
                  });
                },
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  /// Pick image from given source
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 800,
        maxHeight: 800,
      );
      if (picked != null) {
        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString("user_id") ?? "0";
        await prefs.setString('unified_profile_image_path_$userId', picked.path);
        setState(() {
          _profileImage = File(picked.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Could not pick image: $e")),
        );
      }
    }
  }

  /// Logout
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Logout"),
        content: const Text("Are you sure you want to logout?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF394965),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Logout"),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove("user_id");
      await prefs.remove("username");
      await prefs.remove("email");
      await prefs.remove("phone");
      await prefs.remove("role");
      await prefs.remove("is_self_managed");

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _showManageRolesDialog() async {
    final prefs = await SharedPreferences.getInstance();
    final currentRoleStr = prefs.getString('role') ?? 'renter';
    final userId = prefs.getString('user_id') ?? '';
    
    List<String> selectedRoles = currentRoleStr.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            bool isSaving = false;

            Widget buildCheckbox(String label, String value) {
              return CheckboxListTile(
                title: Text(label),
                value: selectedRoles.contains(value),
                activeColor: const Color(0xFF394965),
                onChanged: isSaving ? null : (bool? checked) {
                  setDialogState(() {
                    if (checked == true) {
                      selectedRoles.add(value);
                    } else {
                      selectedRoles.remove(value);
                    }
                  });
                },
              );
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text("Manage Roles", style: TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Select the roles you want to use in this app:", style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 10),
                    buildCheckbox("Renter", "renter"),
                    buildCheckbox("Owner", "owner"),
                    buildCheckbox("Manager", "manager"),
                  ],
                ),
              ),
              actions: [
                if (!isSaving)
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
                  ),
                ElevatedButton(
                  onPressed: isSaving ? null : () async {
                    if (selectedRoles.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select at least one role"), backgroundColor: Colors.red));
                      return;
                    }

                    setDialogState(() => isSaving = true);
                    
                    try {
                      final newRolesStr = selectedRoles.join(",");
                      
                      final res = await http.post(
                        Uri.parse("${ApiConstants.apiUrl}update_roles"),
                        headers: {"Accept": "application/json", "Content-Type": "application/json"},
                        body: jsonEncode({
                          "user_id": userId,
                          "role": newRolesStr
                        })
                      );
                      
                      if (!mounted) return;
                      Navigator.pop(ctx); // pop dialog
                      
                      final data = jsonDecode(res.body);
                      if (res.statusCode == 200 && data["status"] == true) {
                        await prefs.setString('role', newRolesStr);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Roles updated successfully!"), backgroundColor: Colors.green));
                        
                        if (mounted) {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (_) => const propify_front.FrontPage()),
                            (route) => false,
                          );
                        }
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data["message"] ?? "Failed to update roles"), backgroundColor: Colors.red));
                      }
                    } catch (e) {
                      if (!mounted) return;
                      setDialogState(() => isSaving = false);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Network Error"), backgroundColor: Colors.red));
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF394965)),
                  child: isSaving 
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text("Save Roles", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFF394965);
    const Color darkNavy = Color(0xFF212E43);
    const Color softBg = Color(0xFFEEF3F7);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: darkNavy, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: primaryColor,
                shape: BoxShape.circle,
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 10),
            const Text(
              "Profile",
              style: TextStyle(color: darkNavy, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: GestureDetector(
              onTap: _logout,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.logout, color: Colors.red, size: 20),
              ),
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 30),
            // Avatar with Gradient Border
            GestureDetector(
              onTap: _showImageSourceSheet,
              child: Container(
                width: 130,
                height: 130,
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [primaryColor, darkNavy],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: _profileImage != null
                        ? Image.file(_profileImage!, fit: BoxFit.cover)
                        : Container(
                            color: softBg,
                            child: Center(
                              child: Text(
                                widget.username.isNotEmpty ? widget.username[0].toUpperCase() : 'U',
                                style: const TextStyle(fontSize: 40, color: primaryColor, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.username,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: softBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.email,
                style: const TextStyle(color: primaryColor, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
            const SizedBox(height: 30),
            // Account Information Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(color: primaryColor, borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(width: 8),
                  const Text("Account Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildOptionTile(
                          icon: Icons.person_outline,
                          title: "Full Name",
                          subtitle: widget.username,
                          iconColor: primaryColor,
                        ),
                        const Divider(height: 1, indent: 56, endIndent: 16),
                        _buildOptionTile(
                          icon: Icons.phone_android_outlined,
                          title: "Phone Number",
                          subtitle: widget.phone,
                          iconColor: primaryColor,
                        ),
                        const Divider(height: 1, indent: 56, endIndent: 16),
                        _buildOptionTile(
                          icon: Icons.admin_panel_settings_outlined,
                          title: "Account Roles",
                          subtitle: "Add or Manage Roles",
                          iconColor: primaryColor,
                          onTap: _showManageRolesDialog,
                          trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                        ),
                        const Divider(height: 1, indent: 56, endIndent: 16),
                        _buildOptionTile(
                          icon: Icons.menu_book_rounded,
                          title: "Propify App Guidelines",
                          subtitle: "View Guidelines & Download Manual",
                          iconColor: primaryColor,
                          onTap: () {
                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (context) => const AppGuidePopup(),
                            );
                          },
                          trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _logout,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout_rounded, color: Colors.white),
                          SizedBox(width: 10),
                          Text(
                            "Sign Out of Propify",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(subtitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
      ),
      trailing: trailing,
    );
  }
}
