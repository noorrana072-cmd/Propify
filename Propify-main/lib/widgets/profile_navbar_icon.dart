import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../unified_profile_screen.dart';

import '../login_screen.dart';

class ProfileNavBarIcon extends StatefulWidget {
  final Color iconColor;
  const ProfileNavBarIcon({super.key, required this.iconColor});

  @override
  State<ProfileNavBarIcon> createState() => _ProfileNavBarIconState();
}

class _ProfileNavBarIconState extends State<ProfileNavBarIcon> {
  String? _imagePath;
  String _usernameLetter = 'U';
  String _name = 'User';
  String _email = '';
  String _phone = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString("user_id") ?? "0";
    final path = prefs.getString('unified_profile_image_path_$userId');
    final name = prefs.getString('username') ?? 'User';
    final email = prefs.getString('email') ?? '';
    final phone = prefs.getString('phone') ?? '';
    if (mounted) {
      setState(() {
        _imagePath = path;
        _name = name;
        _email = email;
        _phone = phone;
        if (name.isNotEmpty) {
          _usernameLetter = name[0].toUpperCase();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget avatarChild;
    if (_imagePath != null && File(_imagePath!).existsSync()) {
      avatarChild = ClipOval(
        child: Image.file(
          File(_imagePath!),
          width: 32,
          height: 32,
          fit: BoxFit.cover,
        ),
      );
    } else {
      avatarChild = Center(
        child: Text(
          _usernameLetter,
          style: TextStyle(
            color: widget.iconColor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () async {
        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString("user_id");
        if (userId == null || userId.isEmpty || userId == "0") {
          if (mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            );
          }
          return;
        }

        if (mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => UnifiedProfileScreen(
                username: _name,
                email: _email,
                phone: _phone,
              ),
            ),
          );
          // Refresh when returning back from Profile screen
          _loadProfile();
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.iconColor.withOpacity(0.12),
          border: Border.all(color: widget.iconColor.withOpacity(0.3), width: 1),
        ),
        child: avatarChild,
      ),
    );
  }
}
