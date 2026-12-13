import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:http/http.dart' as http;
import 'job_detail_screen.dart';
import 'active_jobs_screen.dart';
import 'job_history_screen.dart';
import 'vendor_profile_screen.dart';
import '../manager/notification_screen.dart';
import 'package:propify/api_constants.dart';
import 'vendor_bottom_nav.dart';
import '../owner/owner_screen.dart';
import '../manager/manager_screen.dart';
import '../renter/renter_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/vendor_providers.dart';

// â”€â”€â”€ Color Constants â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const _kNavy = Color(0xFF394965);
const _kCyan = Color(0xFF394965);
const _kBg = Color(0xFFFAFBFF);
const _kCard = Color(0xFFFFFFFF);
const _kDivider = Color(0xFFE5EFF5);
const _kTextHead = Color(0xFF212E43);
const _kTextMuted = Color(0xFF7A8899);
const _kSuccess = Color(0xFF22C55E);
const _kWarning = Color(0xFFF59E0B);
const kHighPriority = Color(0xFFF15A4A);
const kMedPriority = Color(0xFFF59E0B);
const kLowPriority = Color(0xFF394965);

// â”€â”€â”€ Models â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€


class DashboardStats {
  final int newJobs, inProgress, completed;
  DashboardStats({
    required this.newJobs,
    required this.inProgress,
    required this.completed,
  });
  factory DashboardStats.fromJson(Map<String, dynamic> j) => DashboardStats(
    newJobs: int.tryParse(j['new_jobs']?.toString() ?? '0') ?? 0,
    inProgress: int.tryParse(j['in_progress']?.toString() ?? '0') ?? 0,
    completed: int.tryParse(j['completed']?.toString() ?? '0') ?? 0,
  );
}

// â”€â”€â”€ VendorScreen â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class VendorScreen extends ConsumerStatefulWidget {
  final String username;
  final String email;
  final String phone;
  final String vendorId;

  const VendorScreen({
    super.key,
    required this.username,
    required this.email,
    required this.phone,
    required this.vendorId,
  });

  @override
  ConsumerState<VendorScreen> createState() => _VendorScreenState();
}

class _VendorScreenState extends ConsumerState<VendorScreen> {
  int _tab = 0;
  DateTime? _lastBackPressed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(vendorDashboardProvider.notifier).fetchDashboard(widget.vendorId);
    });
  }

  // â”€â”€â”€ API â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _fetchDashboard() async {
    await ref.read(vendorDashboardProvider.notifier).refreshDashboard(widget.vendorId);
  }

  // â”€â”€â”€ Navigation â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  void _onTabTapped(int idx) {
    if (idx == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ActiveJobsScreen(vendorId: widget.vendorId),
        ),
      );
      return;
    }
    if (idx == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => JobHistoryScreen(vendorId: widget.vendorId),
        ),
      );
      return;
    }
    setState(() => _tab = idx);
  }

  Future<void> _openJobDetail(JobItem job) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JobDetailScreen(
          assignmentId: job.assignmentId,
          requestId: job.requestId,
          title: job.title,
          priority: job.priority,
          description: job.description,
          propertyTitle: job.propertyTitle,
          propertyAddress: job.propertyAddress,
          city: job.city,
          renterName: job.renterName,
          renterPhone: job.renterPhone,
          category: job.category,
          assignedAt: job.assignedAt,
          vendorId: widget.vendorId,
        ),
      ),
    );
    if (result == 'accepted' || result == 'declined') _fetchDashboard();
  }

  // â”€â”€â”€ Build â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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
              backgroundColor: _kNavy,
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
        backgroundColor: _kBg,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
        bottomNavigationBar: const VendorBottomNavBar(
          currentIndex: 0,
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF212E43).withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VendorProfileScreen(
                    vendorId: widget.vendorId,
                    username: widget.username,
                    email: widget.email,
                    phone: widget.phone,
                  ),
                ),
              );
            },
            child: Container(
              width: 42,
              height: 42,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFBACBD4).withOpacity(0.5), width: 1.5),
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    const Text(
                      'Propify',
                      style: TextStyle(
                        color: _kTextHead,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00ACC1).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF00ACC1).withOpacity(0.3), width: 1),
                      ),
                      child: const Text(
                        "Vendor",
                        style: TextStyle(
                          color: Color(0xFF00ACC1),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Manage assignments & tasks',
                  style: TextStyle(
                    color: _kTextMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Poppins',
                  ),
                ),
              ],
            ),
          ),
          NotificationBadge(
            role: 'vendor',
            child: IconButton(
              icon: const Icon(Icons.notifications_none_rounded, color: _kNavy),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationScreen(role: 'vendor'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final state = ref.watch(vendorDashboardProvider);

    if (state.isLoading && state.newJobsList.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: _kNavy),
            SizedBox(height: 16),
            Text('Loading jobs...', style: TextStyle(color: _kTextMuted, fontWeight: FontWeight.w600, fontFamily: 'Poppins')),
          ],
        ),
      );
    }
    if (state.error != null && state.newJobsList.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off, color: Colors.grey, size: 48),
              const SizedBox(height: 12),
              Text(
                state.error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 14, fontFamily: 'Poppins'),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _fetchDashboard,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kNavy,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: const Text('Retry', style: TextStyle(color: Colors.white, fontFamily: 'Poppins')),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: _kNavy,
      backgroundColor: Colors.white,
      onRefresh: _fetchDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatCards(state),
            const SizedBox(height: 24),
            _buildNewJobsSection(state.newJobsList),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF00ACC1), // Vendor Teal
            Color(0xFF394965), // Scandinavian Navy
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00ACC1).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Welcome, ${widget.username}! ðŸ‘‹",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Vendor Portal active â€¢ Manage your assigned maintenance jobs and updates here.",
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              height: 1.4,
              fontFamily: 'Poppins',
            ),
          ),
        ],
      ),
    );
  }

  // â”€â”€â”€ Stat Cards â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildStatCards(VendorDashboardState state) {
    return Row(
      children: [
        _statCard('New Jobs', state.newJobs, _kNavy),
        const SizedBox(width: 10),
        _statCard('In Progress', state.inProgress, const Color(0xFFF59E0B)),
        const SizedBox(width: 10),
        _statCard('Completed', state.completed, _kSuccess),
      ],
    );
  }

  Widget _statCard(String label, int count, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.12), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _kTextHead,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              fontFamily: 'Poppins',
            ),
          ),
        ],
      ),
    ),
  );

  // â”€â”€â”€ New Jobs â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildNewJobsSection(List<JobItem> newJobsList) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'NEW JOBS',
          style: TextStyle(
            color: _kTextMuted,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            fontFamily: 'Poppins',
          ),
        ),
        const SizedBox(height: 12),
        if (newJobsList.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 40),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5EFF5)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF212E43).withOpacity(0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(Icons.inbox_outlined, color: _kTextMuted.withOpacity(0.5), size: 40),
                const SizedBox(height: 8),
                const Text(
                  'No new jobs at the moment',
                  style: TextStyle(color: _kTextHead, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                ),
              ],
            ),
          )
        else
          ...newJobsList.map((job) => _buildJobCard(job)),
      ],
    );
  }

  Widget _buildJobCard(JobItem job) {
    Color pc;
    String pl;
    switch (job.priority.toLowerCase()) {
      case 'high':
        pc = kHighPriority;
        pl = 'High';
        break;
      case 'medium':
        pc = kMedPriority;
        pl = 'Medium';
        break;
      default:
        pc = kLowPriority;
        pl = 'Low';
    }

    return GestureDetector(
      onTap: () => _openJobDetail(job),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF212E43).withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
          border: Border.all(color: const Color(0xFFE5EFF5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    job.title,
                    style: const TextStyle(
                      color: _kTextHead,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: pc.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    pl,
                    style: TextStyle(
                      color: pc,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${job.propertyTitle} - ${job.city}',
              style: const TextStyle(
                color: _kTextMuted,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 2),
            Text(
              job.propertyAddress,
              style: TextStyle(
                color: _kTextMuted.withOpacity(0.8),
                fontSize: 12,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFBACBD4).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    job.category,
                    style: const TextStyle(color: _kNavy, fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.person_outline_rounded,
                  color: _kTextMuted,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  job.renterName,
                  style: TextStyle(color: _kTextMuted, fontSize: 12, fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                ),
                const Spacer(),
                Icon(
                  Icons.chevron_right_rounded,
                  color: _kTextMuted.withOpacity(0.5),
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _actionBtn(
                    'Accept Job',
                    _kNavy,
                    Colors.white,
                    null,
                    () => _openJobDetail(job),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _actionBtn(
                    'Decline',
                    Colors.white,
                    const Color(0xFFF15A4A),
                    const Color(0xFFF15A4A),
                    () => _openJobDetail(job),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionBtn(
    String label,
    Color bg,
    Color textColor,
    Color? border,
    VoidCallback onTap,
  ) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: border != null ? Border.all(color: border, width: 1.5) : null,
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 13,
          fontFamily: 'Poppins',
        ),
      ),
    ),
  );

}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}
