import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'add_property_screen.dart';
import 'total_assets_screen.dart';
import 'rental_applications_screen.dart';
import 'owner_financial_reports_screen.dart';
import 'profile_screen.dart';
import 'owner_chat_list_screen.dart';
import 'owner_property_details_screen.dart';
import 'package:propify/owner/owner_search_screen.dart';
import 'package:dio/dio.dart' as dio;
import 'package:propify/utils/api_cache_helper.dart';
import 'package:propify/utils/time_utils.dart';
import '../manager/manager_screen.dart';
import '../renter/renter_screen.dart';
import '../manager/notification_screen.dart';
import '../manager/maintenance_jobs_screen.dart';
import 'package:propify/api_constants.dart';
import 'owner_bottom_nav.dart';
import '../main.dart' show FrontPage; // âœ… ADDED for dashboard navigation
import '../unified_notification_screen.dart';
import 'owner_app_bar_actions.dart';
import '../widgets/skeleton_loaders.dart';
import 'package:propify/utils/app_event_bus.dart';
import '../providers/owner_providers.dart';

class OwnerScreen extends ConsumerStatefulWidget {
  final String username;
  final String email;
  final String phone;
  final bool isSelfManaged;

  const OwnerScreen({
    super.key,
    required this.username,
    required this.email,
    required this.phone,
    this.isSelfManaged = false,
  });

  @override
  ConsumerState<OwnerScreen> createState() => _OwnerScreenState();
}

class _OwnerScreenState extends ConsumerState<OwnerScreen> {
  int _selectedIndex = 0;

  String _displayName = "";
  String _profileImagePath = "";
  DateTime? _lastBackPressed;

  // Riverpod manages these states now
  late bool hasSelfManagedProperties;


  final List<String> _monthLabels = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec'
  ];

  Timer? _refreshTimer;
  StreamSubscription? _eventSubscription;

  Future<void> _refreshData() async {
    await Future.wait([
      ref.read(ownerDashboardProvider.notifier).fetchDashboard(),
      ref.read(ownerPropertiesProvider.notifier).fetchProperties(),
    ]);
  }

  @override
  void initState() {
    super.initState();

    _displayName = widget.username;
    hasSelfManagedProperties = widget.isSelfManaged;
    _loadProfileFromPrefs();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
    });

    // 🔥 Auto refresh every 30 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _refreshData();
    });

    // Auto-refresh on events
    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) _refreshData();
    });
  }



  @override
  void dispose() {
    _eventSubscription?.cancel();
    _refreshTimer?.cancel();
    super.dispose();
  }

  // FETCH METHODS MOVED TO RIVERPOD PROVIDERS


  Future<void> _loadProfileFromPrefs() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString("user_id") ?? "0";
    final role = prefs.getString("role") ?? "owner";
    final isSelf = prefs.getBool("is_self_managed") ?? widget.isSelfManaged;
    setState(() {
      _displayName      = prefs.getString("username") ?? widget.username;
      _profileImagePath = prefs.getString("profile_image_path_${role}_$userId") ?? "";
      hasSelfManagedProperties = isSelf;
    });
  }

  void _navigate(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _loadProfileFromPrefs();
    _refreshData(); // refresh on return
  }

  // ── LIVE CHART WIDGET ──
  Widget _buildLiveChart() {
    final dashboard = ref.watch(ownerDashboardProvider);
    final chartValues = dashboard.chartValues;
    final thisMonth = dashboard.thisMonth;
    final totalCollected = dashboard.totalCollected;
    final growth = dashboard.growth;

    double maxVal = chartValues.reduce((a, b) => a > b ? a : b);
    if (maxVal == 0) maxVal = 1;
    int currentMonthIndex = DateTime.now().month - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF212E43).withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Revenue Analytics",
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: Color(0xFF212E43),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "Monthly performance overview",
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),

                ],
              ),

              const SizedBox(height: 20),

              // ── Sub info row ──
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _miniInfo(
                      "This Month",
                      "PKR ${_fmt(thisMonth)}",
                      const Color(0xFF394965),
                    ),
                    const SizedBox(width: 24),
                    _miniInfo(
                      "Total Revenue",
                      "PKR ${_fmt(totalCollected)}",
                      const Color(0xFF212E43),
                    ),
                    const SizedBox(width: 24),
                    _miniInfo(
                      "Growth",
                      "${growth >= 0 ? '+' : ''}$growth%",
                      growth >= 0 ? Colors.green : Colors.red,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── LINE CHART ──
              dashboard.isLoading
                  ? const SkeletonContainer(
                      width: double.infinity,
                      height: 180,
                      borderRadius: 16,
                    )
                  : SizedBox(
                      height: 180,
                      child: LineChart(
                        LineChartData(
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: maxVal / 4,
                            getDrawingHorizontalLine: (value) => FlLine(
                              color: Colors.grey[100],
                              strokeWidth: 1,
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 30,
                                interval: 1,
                                getTitlesWidget: (value, meta) {
                                  int idx = value.toInt();
                                  if (idx < 0 || idx >= _monthLabels.length) return const SizedBox();
                                  // Show every 2nd label to avoid crowding
                                  if (idx % 2 != 0 && idx != currentMonthIndex) return const SizedBox();
                                  
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      _monthLabels[idx],
                                      style: TextStyle(
                                        color: idx == currentMonthIndex 
                                            ? const Color(0xFF394965) 
                                            : Colors.grey[400],
                                        fontWeight: idx == currentMonthIndex 
                                            ? FontWeight.bold 
                                            : FontWeight.w500,
                                        fontSize: 10,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                interval: maxVal / 4,
                                getTitlesWidget: (value, meta) {
                                  if (value == 0) return const SizedBox();
                                  return Text(
                                    _fmt(value),
                                    style: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  );
                                },
                                reservedSize: 35,
                              ),
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          minX: 0,
                          maxX: 11,
                          minY: 0,
                          maxY: maxVal * 1.2,
                          lineBarsData: [
                            LineChartBarData(
                              spots: List.generate(12, (i) => FlSpot(i.toDouble(), chartValues[i])),
                              isCurved: true,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF394965), Color(0xFF56C7D6)],
                              ),
                              barWidth: 4,
                              isStrokeCapRound: true,
                              dotData: FlDotData(
                                show: true,
                                getDotPainter: (spot, percent, barData, index) {
                                  if (index == currentMonthIndex) {
                                    return FlDotCirclePainter(
                                      radius: 6,
                                      color: Colors.white,
                                      strokeWidth: 3,
                                      strokeColor: const Color(0xFF394965),
                                    );
                                  }
                                  return FlDotCirclePainter(
                                    radius: 0,
                                    color: Colors.transparent,
                                  );
                                },
                              ),
                              belowBarData: BarAreaData(
                                show: true,
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFF394965).withOpacity(0.2),
                                      const Color(0xFF394965).withOpacity(0.0),
                                    ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ],
                          lineTouchData: LineTouchData(
                            enabled: true,
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipColor: (_) => const Color(0xFF212E43),
                              tooltipRoundedRadius: 12,
                              getTooltipItems: (touchedSpots) {
                                return touchedSpots.map((spot) {
                                  return LineTooltipItem(
                                    "${_monthLabels[spot.x.toInt()]}\n",
                                    const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: "PKR ${_fmt(spot.y)}",
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.8),
                                          fontWeight: FontWeight.w500,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList();
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniInfo(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 10, color: Colors.grey)),
        Text(value,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color)),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey)),
      ],
    );
  }

  // â€”â€”â€” Format number: 50000 â†’ 50K â€”â€”â€”
  String _fmt(double val) {
    if (val >= 1000000) return "${(val / 1000000).toStringAsFixed(1)}M";
    if (val >= 1000) return "${(val / 1000).toStringAsFixed(0)}K";
    return val.toStringAsFixed(0);
  }



  // â€”â€”â€” SEARCH BOTTOM SHEET (same as original) â€”â€”â€”
  void _showSearch() {
    final myProperties = ref.read(ownerPropertiesProvider).properties;
    
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => OwnerSearchScreen(
          myProperties: myProperties,
          ownerUsername: widget.username,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Widget _chip(String label, VoidCallback onTap) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      backgroundColor: const Color(0xFF394965).withOpacity(0.1),
      labelStyle: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold),
      onPressed: onTap,
    );
  }

  // â€”â€”â€” PROFILE AVATAR (same as original) â€”â€”â€”
  Widget _profileAvatar({double radius = 18}) {
    if (_profileImagePath.isNotEmpty &&
        File(_profileImagePath).existsSync()) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: FileImage(File(_profileImagePath)),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF394965),
      child: Text(
        _displayName.isNotEmpty ? _displayName[0].toUpperCase() : 'O',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.85,
        ),
      ),
    );
  }

  Widget _homeScreen() {
    final dashboard = ref.watch(ownerDashboardProvider);
    final propsState = ref.watch(ownerPropertiesProvider);
    final myProperties = propsState.properties;
    final recentActivities = dashboard.recentActivities;

    return SafeArea(
      child: Column(
        children: [
          // STATIC OVAL SEARCH BAR AT TOP
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(50),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF394965).withOpacity(0.10),
                    spreadRadius: 0,
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                readOnly: true,
                onTap: _showSearch,
                style: const TextStyle(color: Color(0xFF212E43), fontSize: 14),
                decoration: InputDecoration(
                  hintText: "Search properties, tenants...",
                  hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF394965)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(50),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                ),
              ),
            ),
          ),

          // SCROLLABLE CONTENT
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshData,
              color: const Color(0xFF212E43),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    // LIVE CHART
                    _buildLiveChart(),

                    // Horizontal Properties Carousel
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("My Assets", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF212E43))),
                          InkWell(
                            onTap: () => _navigate(const TotalAssetsScreen()),
                            child: const Text("View All", style: TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ],
                      ),
                    ),
                    myProperties.isEmpty && dashboard.isLoading
                        ? const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: Color(0xFF394965))))
                        : myProperties.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Text("No properties found.", style: TextStyle(color: Colors.grey)),
                              )
                            : SizedBox(
                                height: 185,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  itemCount: myProperties.length > 5 ? 5 : myProperties.length,
                                  itemBuilder: (context, index) {
                                    return _buildPropertyCard(myProperties[index]);
                                  },
                                ),
                              ),

                    // Recent Activity
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Recent Activity", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF212E43))),
                          InkWell(
                            onTap: () => _navigate(const UnifiedNotificationScreen()),
                            child: const Text("View All", style: TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ],
                      ),
                    ),
                    if (recentActivities.isEmpty && dashboard.isLoading)
                      const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: Color(0xFF394965))))
                    else if (recentActivities.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text("No recent activities found.", style: TextStyle(color: Colors.grey)),
                      )
                    else
                      ...recentActivities.map((act) => _buildActivityTile(act)),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // â€”â€”â€” PREMIUM PROPERTY CAROUSEL CARD â€”â€”â€”
  Widget _buildPropertyCard(dynamic property) {
    String rawImage = property["image"]?.toString() ?? "";
    String imageUrl = rawImage.startsWith("http") ? rawImage : ApiConstants.baseUrl + rawImage;
    String title = (property["title"] ?? "Property").toString();
    String rent = property["rent_amount"]?.toString() ?? "0";
    String status = property["status"]?.toString() ?? "Available";
    bool isRented = status.toLowerCase() == "rented" || status.toLowerCase() == "occupied";

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PropertyDetailsScreen(
              propertyId: property["id"].toString(),
              passedImageUrl: imageUrl,
            ),
          ),
        );
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF394965).withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // IMAGE
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Image.network(
                    imageUrl,
                    height: 95,
                    width: 160,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 95,
                      color: Colors.grey[200],
                      child: const Icon(Icons.image_not_supported, color: Colors.grey),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isRented ? const Color(0xFF2CA363) : const Color(0xFFF59E0B),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isRented ? "Rented" : "Available",
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            // TEXT DETAILS
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF212E43)),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.payments_outlined, size: 12, color: Color(0xFF394965)),
                      const SizedBox(width: 4),
                      Text(
                        "PKR $rent",
                        style: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // â€”â€”â€” RECENT ACTIVITY TILE â€”â€”â€”
  Widget _buildActivityTile(dynamic act) {
    String title = act['title'] ?? 'Activity';
    String message = act['message'] ?? '';
    String timeStr = act['created_at'] ?? '';
    
    String displayTime = AppTimeUtils.formatTimeAgo(timeStr, short: true);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF212E43).withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ]
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF394965).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_active_outlined, color: Color(0xFF394965), size: 20),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF212E43))),
          subtitle: Text(message, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          trailing: Text(displayTime, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w500)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final now = DateTime.now();
        if (_lastBackPressed == null || now.difference(_lastBackPressed!) > const Duration(seconds: 2)) {
          _lastBackPressed = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("Press back again to exit Propify", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
              backgroundColor: const Color(0xFF71717A),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              margin: const EdgeInsets.only(bottom: 20, left: 20, right: 20),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F9FA),
        
        // ── Floating Action Button (Add Property) ──
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: const OwnerFloatingActionButton(),

        // ── Appbar ──
        appBar: buildOwnerAppBar(context, "Propify"),

        body: _homeScreen(),

        // -- BOTTOM NAV (ORIGINAL) --
        bottomNavigationBar: const OwnerBottomNavBar(currentIndex: 0),
      ),
    );
  }
}



