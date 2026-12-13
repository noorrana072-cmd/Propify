import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pay_rent_screen.dart';
import 'report_issue_screen.dart';
import 'chat_manager_screen.dart';
import 'my_issues_screen.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/api_cache_helper.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'my_home_detail_screen.dart';
import '../providers/renter_providers.dart';

class MyHomeScreen extends ConsumerStatefulWidget {
  final Function(int)? onTabChange;
  const MyHomeScreen({super.key, this.onTabChange, String? userId});

  @override
  ConsumerState<MyHomeScreen> createState() => _MyHomeScreen();
}

class _MyHomeScreen extends ConsumerState<MyHomeScreen> {
  String baseUrl = "${ApiConstants.baseUrl}";

  // ── COLORS ── Scandinavian Navy/Coral Theme ──────────────────
  static const Color bgDark = Color(0xFFF4F9FA);
  static const Color bgCard = Color(0xFFFFFFFF);
  static const Color accentGreen = Color(0xFF394965);
  static const Color darkGreen = Color(0xFF212E43);
  static const Color mutedGreen = Color(0xFFBACBD4);
  static const Color textPrimary = Color(0xFF212E43);
  static const Color textMuted = Color(0xFF7A8899);
  static const Color redAccent = Color(0xFFF15A4A);
  static const Color amberAccent = Color(0xFFF59E0B);
  static const Color tealAccent = Color(0xFF394965);

  Timer? _refreshTimer;
  StreamSubscription? _eventSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchDashboardRiverpod();
    });
    
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchDashboardRiverpod();
    });

    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _fetchDashboardRiverpod();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _eventSubscription?.cancel();
    super.dispose();
  }

  Future<void> _fetchDashboardRiverpod() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? userId = prefs.getString('user_id');
    if (userId != null && userId.isNotEmpty) {
      ref.read(renterDashboardProvider.notifier).fetchDashboard(userId);
    }
  }

  Future<void> _refreshDashboardRiverpod() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? userId = prefs.getString('user_id');
    if (userId != null && userId.isNotEmpty) {
      await ref.read(renterDashboardProvider.notifier).refreshDashboard(userId);
    }
  }

  String formatPrice(String? amount) {
    if (amount == null) return "Rs 0";
    try {
      return "PKR ${NumberFormat('#,###').format(double.parse(amount))}";
    } catch (e) {
      return "PKR $amount";
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboardState = ref.watch(renterDashboardProvider);
    final loading = dashboardState.isLoading && dashboardState.properties.isEmpty;
    final properties = dashboardState.properties;

    if (loading) {
      return const Scaffold(
        backgroundColor: bgDark,
        body: Center(
          child: CircularProgressIndicator(
            color: accentGreen,
          ),
        ),
      );
    }

    if (properties.isEmpty) {
      return Scaffold(
        backgroundColor: bgDark,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: accentGreen.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.home_outlined,
                    size: 40,
                    color: accentGreen,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  "No Property Assigned",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Aapko abhi koi property assign nahi ki gayi. Pehle kisi property ke liye apply karein.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: textMuted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton.icon(
                  onPressed: _refreshDashboardRiverpod,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text("Refresh"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bgDark,
      body: RefreshIndicator(
        color: accentGreen,
        backgroundColor: bgCard,
        onRefresh: _refreshDashboardRiverpod,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: properties.length,
          itemBuilder: (context, index) {
            final prop = properties[index];
            String image = baseUrl + (prop["image"] ?? "");
            return GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MyHomeDetailScreen(propertyData: prop),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildPropertyListCard(prop, image),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPropertyListCard(Map prop, String image) {
    return Container(
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: darkGreen.withOpacity(0.08),
            spreadRadius: 0,
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Stack(
              children: [
                Image.network(
                  image,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 140,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF1A5C3A), Color(0xFF0D3825)],
                      ),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.broken_image_outlined, size: 40, color: Colors.white38),
                        SizedBox(height: 8),
                        Text("Image not available", style: TextStyle(color: Colors.white54, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4ADE80).withOpacity(0.95),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          "Active Lease",
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prop["title"] ?? "",
                  style: const TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "${prop["city"] ?? ""}",
                      style: const TextStyle(color: textMuted, fontSize: 12),
                    ),
                    Text(
                      formatPrice(prop["rent"]?.toString()),
                      style: const TextStyle(color: accentGreen, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Text("Tap for details", style: TextStyle(color: mutedGreen, fontSize: 11)),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: mutedGreen),
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}
