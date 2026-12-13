import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'owner_screen.dart';
import '../renter/renter_screen.dart';
import '../manager/manager_screen.dart';
import '../manager/notification_screen.dart';
import '../main.dart' show FrontPage;
import '../widgets/profile_navbar_icon.dart';

const Color _kGreen = Color(0xFF394965);

/// Shared white/green AppBar for all Owner sub-screens.
/// Includes role switcher + profile button + notification badge.
List<Widget> buildOwnerAppBarActions(BuildContext context) {
  return [
    SizedBox(
      width: 36,
      child: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        icon: const Icon(Icons.swap_horiz, color: _kGreen, size: 24),
        tooltip: "Switch Role",
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onSelected: (value) async {
          if (value == 'owner') return; // already here

          final prefs = await SharedPreferences.getInstance();
          final name = prefs.getString('username') ?? 'User';
          final email = prefs.getString('email') ?? '';
          final phone = prefs.getString('phone') ?? '';
          final id = prefs.getString('user_id') ?? '';
          final isSelf = prefs.getBool('is_self_managed') ?? false;

          if (value == 'manager') {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => ManagerScreen(
                  username: name,
                  email: email,
                  phone: phone,
                  managerId: id,
                ),
              ),
              (route) => false,
            );
          } else if (value == 'renter') {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => RenterScreen(
                  username: name,
                  email: email,
                  phone: phone,
                ),
              ),
              (route) => false,
            );
          }
        },
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'owner',
            child: Row(children: [
              Icon(Icons.home_work, color: _kGreen),
              SizedBox(width: 8),
              Text("Owner Mode",
                  style: TextStyle(fontWeight: FontWeight.bold, color: _kGreen)),
            ]),
          ),
          const PopupMenuItem(
            value: 'manager',
            child: Row(children: [
              Icon(Icons.admin_panel_settings_outlined, color: Colors.black54),
              SizedBox(width: 8),
              Text("Manager Mode"),
            ]),
          ),
          const PopupMenuItem(
            value: 'renter',
            child: Row(children: [
              Icon(Icons.search_outlined, color: Colors.black54),
              SizedBox(width: 8),
              Text("Renter Mode"),
            ]),
          ),
        ],
      ),
    ),
    const SizedBox(width: 4),
    const ProfileNavBarIcon(iconColor: _kGreen),
    const SizedBox(width: 4),
    SizedBox(
      width: 36,
      child: NotificationBadge(
        role: 'owner',
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          icon: const Icon(Icons.notifications_outlined, color: _kGreen, size: 24),
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationScreen(role: 'owner'),
              ),
            );
          },
          tooltip: "Notifications",
        ),
      ),
    ),
    const SizedBox(width: 8),
  ];
}

/// White/green AppBar widget reusable in all owner sub-screens.
AppBar buildOwnerAppBar(BuildContext context, String title) {
  final hasBackButton = Navigator.canPop(context);
  return AppBar(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    elevation: 0,
    centerTitle: false,
    titleSpacing: 0,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Container(height: 1, color: const Color(0xFFE5EFF5)),
    ),
    leading: hasBackButton
        ? IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF212E43), size: 20),
            onPressed: () => Navigator.pop(context),
          )
        : null,
    title: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!hasBackButton) const SizedBox(width: 8),
        Container(
          width: 32,
          height: 32,
          padding: const EdgeInsets.all(5),
          decoration: const BoxDecoration(
            color: Color(0xFF394965),
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF212E43),
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  fontFamily: 'Poppins',
                ),
                overflow: TextOverflow.ellipsis,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF394965).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF394965).withOpacity(0.3), width: 1),
                ),
                child: const Text(
                  "Owner",
                  style: TextStyle(
                    color: Color(0xFF394965),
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
    actions: buildOwnerAppBarActions(context),
  );
}

