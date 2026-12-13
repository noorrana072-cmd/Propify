import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../owner/owner_screen.dart';
import '../renter/renter_screen.dart';
import '../main.dart' show FrontPage;
import 'notification_screen.dart';
import '../widgets/profile_navbar_icon.dart';

const Color _kNavy = Color(0xFF394965);
const Color _kDarkNavy = Color(0xFF212E43);

List<Widget> buildManagerAppBarActions(BuildContext context) {
  return [

    SizedBox(
      width: 28,
      child: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        icon: const Icon(Icons.swap_horiz, color: _kNavy, size: 22),
        tooltip: "Switch Role",
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onSelected: (value) async {
          if (value == 'manager') return; // already here

          final prefs = await SharedPreferences.getInstance();
          final name = prefs.getString('username') ?? 'User';
          final email = prefs.getString('email') ?? '';
          final phone = prefs.getString('phone') ?? '';
          final isSelf = prefs.getBool('is_self_managed') ?? false;

          if (value == 'owner') {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => OwnerScreen(
                  username: name,
                  email: email,
                  phone: phone,
                  isSelfManaged: isSelf,
                ),
              ),
              (route) => route.isFirst,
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
              (route) => route.isFirst,
            );
          }
        },
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'owner',
            child: Row(
              children: [
                Icon(Icons.home_work_outlined, color: Colors.black54),
                SizedBox(width: 8),
                Text("Owner Mode"),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'manager',
            child: Row(
              children: [
                Icon(Icons.admin_panel_settings, color: _kNavy),
                SizedBox(width: 8),
                Text("Manager Mode", style: TextStyle(fontWeight: FontWeight.bold, color: _kNavy)),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'renter',
            child: Row(
              children: [
                Icon(Icons.search_outlined, color: Colors.black54),
                SizedBox(width: 8),
                Text("Renter Mode"),
              ],
            ),
          ),
        ],
      ),
    ),
    const SizedBox(width: 4),
    const ProfileNavBarIcon(iconColor: _kNavy),
    const SizedBox(width: 4),
    SizedBox(
      width: 28,
      child: NotificationBadge(
        role: 'manager',
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          icon: const Icon(Icons.notifications_outlined, color: _kNavy, size: 22),
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationScreen(role: 'manager'),
              ),
            );
          },
          tooltip: "Notifications",
        ),
      ),
    ),
    const SizedBox(width: 6),
  ];
}

AppBar buildManagerAppBar(BuildContext context, String title) {
  final hasBackButton = Navigator.canPop(context);
  return AppBar(
    backgroundColor: Colors.white,
    elevation: 0,
    centerTitle: false,
    titleSpacing: 0,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Container(height: 1, color: const Color(0xFFE5EFF5)),
    ),
    leading: hasBackButton
        ? IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _kDarkNavy, size: 18),
            onPressed: () => Navigator.pop(context),
          )
        : null,
    title: Row(
      children: [
        if (!hasBackButton) const SizedBox(width: 8),
        Container(
          width: 20,
          height: 20,
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            color: _kNavy,
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            title,
            style: const TextStyle(
              color: _kDarkNavy,
              fontWeight: FontWeight.bold,
              fontSize: 16.0,
              fontFamily: 'Poppins',
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF394965).withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF394965).withOpacity(0.3), width: 0.8),
          ),
          child: const Text(
            "Manager",
            style: TextStyle(
              color: Color(0xFF394965),
              fontSize: 8.0,
              fontWeight: FontWeight.bold,
              fontFamily: 'Poppins',
            ),
          ),
        ),
        const SizedBox(width: 4),
      ],
    ),
    actions: buildManagerAppBarActions(context),
  );
}
