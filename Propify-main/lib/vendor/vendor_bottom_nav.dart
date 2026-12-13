import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'vendor_screen.dart';
import 'active_jobs_screen.dart';
import 'job_history_screen.dart';
import 'vendor_profile_screen.dart';

const Color _kNavy = Color(0xFF394965);

class VendorBottomNavBar extends StatelessWidget {
  final int currentIndex;

  const VendorBottomNavBar({
    super.key,
    required this.currentIndex,
  });

  Future<void> _onTap(BuildContext context, int index) async {
    if (index == currentIndex) return;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    final vendorId = prefs.getString('user_id') ?? prefs.getString('vendor_id') ?? prefs.getInt('vendor_id')?.toString() ?? "";
    final username = prefs.getString('username') ?? "";
    final email = prefs.getString('email') ?? "";
    final phone = prefs.getString('phone') ?? "";

    Widget targetScreen;
    switch (index) {
      case 0:
        targetScreen = VendorScreen(
          vendorId: vendorId,
          username: username,
          email: email,
          phone: phone,
        );
        break;
      case 1:
        targetScreen = ActiveJobsScreen(vendorId: vendorId);
        break;
      case 2:
        targetScreen = JobHistoryScreen(vendorId: vendorId);
        break;
      case 3:
        targetScreen = VendorProfileScreen(
          vendorId: vendorId,
          username: username,
          email: email,
          phone: phone,
        );
        break;
      default:
        return;
    }

    if (index == 0) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => targetScreen),
        (route) => false,
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => targetScreen),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: _kNavy.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        selectedItemColor: _kNavy,
        unselectedItemColor: const Color(0xFFBACBD4),
        backgroundColor: Colors.white,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 0.2, fontFamily: 'Poppins'),
        unselectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, fontFamily: 'Poppins'),
        type: BottomNavigationBarType.fixed,
        onTap: (index) => _onTap(context, index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.work_outline),
            activeIcon: Icon(Icons.work),
            label: "Jobs",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bolt_outlined),
            activeIcon: Icon(Icons.bolt),
            label: "Active",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            activeIcon: Icon(Icons.history),
            label: "History",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: "Profile",
          ),
        ],
      ),
    );
  }
}
