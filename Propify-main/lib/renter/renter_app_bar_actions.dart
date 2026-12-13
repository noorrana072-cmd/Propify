import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'renter_screen.dart';
import '../manager/manager_screen.dart';
import '../owner/owner_screen.dart';
import 'notification_screen.dart';
import '../manager/notification_screen.dart' show NotificationBadge;
import '../main.dart' show FrontPage;
import '../widgets/profile_navbar_icon.dart';

const Color _kDarkEmerald = Color(0xFF047857);

/// Shared white AppBar actions for all Renter sub-screens.
/// Includes profile button + notification badge.
List<Widget> buildRenterAppBarActions(BuildContext context) {
  return [
    const ProfileNavBarIcon(iconColor: _kDarkEmerald),
    NotificationBadge(
      role: 'renter',
      child: IconButton(
        icon: const Icon(Icons.notifications_outlined, color: _kDarkEmerald, size: 22),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const NotificationScreen(),
            ),
          );
        },
        tooltip: "Notifications",
      ),
    ),
    const SizedBox(width: 4),
  ];
}

/// Renter badge widget for AppBar titles
Widget buildRenterBadge() {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: _kDarkEmerald.withOpacity(0.12),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _kDarkEmerald.withOpacity(0.3), width: 1),
    ),
    child: const Text(
      "Renter",
      style: TextStyle(
        color: _kDarkEmerald,
        fontSize: 10,
        fontWeight: FontWeight.bold,
        fontFamily: 'Poppins',
      ),
    ),
  );
}
