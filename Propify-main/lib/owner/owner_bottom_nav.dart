import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'owner_screen.dart';
import 'rental_applications_screen.dart';
import 'owner_financial_reports_screen.dart';
import 'owner_chat_list_screen.dart';
import 'add_property_screen.dart';
import '../manager/notification_screen.dart';

class OwnerBottomNavBar extends StatefulWidget {
  final int currentIndex;

  const OwnerBottomNavBar({
    super.key,
    required this.currentIndex,
  });

  @override
  State<OwnerBottomNavBar> createState() => _OwnerBottomNavBarState();
}

class _OwnerBottomNavBarState extends State<OwnerBottomNavBar> {
  Future<void> _onTap(BuildContext context, int index) async {
    if (index == widget.currentIndex) return;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    final username = prefs.getString("username") ?? "";
    final email = prefs.getString("email") ?? "";
    final phone = prefs.getString("phone") ?? "";

    Widget targetScreen;

    switch (index) {
      case 0:
        targetScreen = OwnerScreen(
          username: username,
          email: email,
          phone: phone,
        );
        break;
      case 1:
        targetScreen = const RentalApplicationsScreen();
        break;
      case 2:
        // Empty space for FAB
        return;
      case 3:
        targetScreen = const OwnerFinancialReportsScreen();
        break;
      case 4:
        targetScreen = const OwnerChatListScreen();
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
            color: const Color(0xFF212E43).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: widget.currentIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF394965),
        unselectedItemColor: Colors.grey.shade500,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 0.2),
        unselectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        onTap: (index) => _onTap(context, index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: "Home",
          ),
          BottomNavigationBarItem(
            icon: NotificationBadge(
              role: 'owner',
              badgeType: 'application',
              child: Icon(Icons.grid_view_outlined),
            ),
            activeIcon: NotificationBadge(
              role: 'owner',
              badgeType: 'application',
              child: Icon(Icons.grid_view_rounded),
            ),
            label: "Apps",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add, color: Colors.transparent),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: NotificationBadge(
              role: 'owner',
              badgeType: 'report',
              child: Icon(Icons.bar_chart_outlined),
            ),
            activeIcon: NotificationBadge(
              role: 'owner',
              badgeType: 'report',
              child: Icon(Icons.bar_chart_rounded),
            ),
            label: "Reports",
          ),
          BottomNavigationBarItem(
            icon: NotificationBadge(
              role: 'owner',
              forChat: true,
              child: Icon(Icons.chat_bubble_outline_rounded),
            ),
            activeIcon: NotificationBadge(
              role: 'owner',
              forChat: true,
              child: Icon(Icons.chat_bubble_rounded),
            ),
            label: "Chat",
          ),
        ],
      ),
    );
  }
}

class OwnerFloatingActionButton extends StatefulWidget {
  const OwnerFloatingActionButton({super.key});

  @override
  State<OwnerFloatingActionButton> createState() => _OwnerFloatingActionButtonState();
}

class _OwnerFloatingActionButtonState extends State<OwnerFloatingActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.scale(
          scale: 1.0 + (_animation.value * 0.1),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF56C7D6).withOpacity(0.5 * _animation.value),
                  blurRadius: 15 + (10 * _animation.value),
                  spreadRadius: 2 + (4 * _animation.value),
                )
              ],
            ),
            child: SizedBox(
              width: 52,
              height: 52,
              child: FloatingActionButton(
                backgroundColor: const Color(0xFF394965),
                elevation: 4,
                shape: const CircleBorder(),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddPropertyScreen()),
                  );
                },
                child: const Icon(Icons.add, color: Colors.white, size: 28),
              ),
            ),
          ),
        );
      },
    );
  }
}
