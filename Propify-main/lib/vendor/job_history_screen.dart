import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/vendor_providers.dart';
import 'package:propify/api_constants.dart';
import 'vendor_bottom_nav.dart';
import 'package:propify/utils/time_utils.dart';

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

// â”€â”€â”€ Model â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€


// â”€â”€â”€ Screen â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class JobHistoryScreen extends ConsumerStatefulWidget {
  final String vendorId;
  const JobHistoryScreen({super.key, required this.vendorId});

  @override
  ConsumerState<JobHistoryScreen> createState() => _JobHistoryScreenState();
}

class _JobHistoryScreenState extends ConsumerState<JobHistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance();
      final vendorId = prefs.getString('user_id') ?? widget.vendorId;
      ref.read(vendorJobHistoryProvider.notifier).fetchHistory(vendorId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // â”€â”€â”€ Fetch â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _fetchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final vendorId = prefs.getString('user_id') ?? widget.vendorId;
    await ref.read(vendorJobHistoryProvider.notifier).refreshHistory(vendorId);
  }

  // â”€â”€â”€ Build â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vendorJobHistoryProvider);
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildTabs(state.completed.length, state.declined.length),
            Expanded(child: _buildBody(state)),
          ],
        ),
      ),
      bottomNavigationBar: const VendorBottomNavBar(currentIndex: 2),
    );
  }

  Widget _buildHeader() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    decoration: BoxDecoration(
      color: Colors.white,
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
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: _kNavy, size: 18),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 36,
          height: 36,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFBACBD4).withOpacity(0.5), width: 1.5),
          ),
          child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text(
                'Job History',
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
        ),
      ],
    ),
  );

  Widget _buildTabs(int completedCount, int declinedCount) => Container(
    color: Colors.white,
    child: TabBar(
      controller: _tabController,
      indicatorColor: _kNavy,
      indicatorWeight: 3,
      labelColor: _kNavy,
      unselectedLabelColor: const Color(0xFFBACBD4),
      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'Poppins'),
      tabs: [
        Tab(text: 'Completed ($completedCount)'),
        Tab(text: 'Declined ($declinedCount)'),
      ],
    ),
  );

  Widget _buildBody(VendorJobHistoryState state) {
    if (state.isLoading && state.completed.isEmpty && state.declined.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: _kNavy));
    }
    if (state.error != null && state.completed.isEmpty && state.declined.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.grey, size: 48),
            const SizedBox(height: 12),
            Text(
              state.error!,
              style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchHistory,
              style: ElevatedButton.styleFrom(
                backgroundColor: _kNavy,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text('Retry', style: TextStyle(color: Colors.white, fontFamily: 'Poppins')),
            ),
          ],
        ),
      );
    }
    return TabBarView(
      controller: _tabController,
      children: [
        _buildList(state.completed, isCompleted: true),
        _buildList(state.declined, isCompleted: false),
      ],
    );
  }

  Widget _buildList(List<HistoryJob> jobs, {required bool isCompleted}) {
    if (jobs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isCompleted ? Icons.check_circle_outline : Icons.cancel_outlined,
              color: _kTextMuted.withOpacity(0.5),
              size: 60,
            ),
            const SizedBox(height: 12),
            Text(
              isCompleted ? 'No completed jobs yet' : 'No declined jobs',
              style: const TextStyle(color: _kTextHead, fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _kNavy,
      backgroundColor: Colors.white,
      onRefresh: _fetchHistory,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: jobs.length,
        itemBuilder: (_, i) =>
            isCompleted ? _completedCard(jobs[i]) : _declinedCard(jobs[i]),
      ),
    );
  }

  // â”€â”€â”€ Completed Card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _completedCard(HistoryJob job) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5EFF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF212E43).withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: const TextStyle(
                        color: _kTextHead,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${job.propertyTitle} - ${job.city}',
                      style: const TextStyle(
                        color: _kTextMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _kSuccess.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: _kSuccess, size: 13),
                    SizedBox(width: 4),
                    Text(
                      'Completed',
                      style: TextStyle(
                        color: _kSuccess,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),
          Divider(color: const Color(0xFFE5EFF5)),
          const SizedBox(height: 6),

          Row(
            children: [
              _chip(job.category, const Color(0xFFBACBD4).withOpacity(0.2), _kNavy),
              const SizedBox(width: 8),
              _chip(
                job.priority.toUpperCase(),
                _priorityColor(job.priority).withOpacity(0.12),
                _priorityColor(job.priority),
              ),
            ],
          ),

          if (job.renterName.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  color: _kTextMuted,
                  size: 13,
                ),
                const SizedBox(width: 4),
                Text(
                  job.renterName,
                  style: TextStyle(color: _kTextMuted, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                ),
                if (job.renterPhone.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Icon(
                    Icons.phone_outlined,
                    color: _kTextMuted,
                    size: 13,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    job.renterPhone,
                    style: TextStyle(color: _kTextMuted, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                  ),
                ],
              ],
            ),
          ],

          if (job.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFBFF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5EFF5)),
              ),
              child: Text(
                job.description,
                style: TextStyle(
                  color: _kTextHead.withOpacity(0.8),
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          _metaItem(
            Icons.calendar_today_rounded,
            job.completedAt.isNotEmpty
                ? 'Completed: ${_formatDate(job.completedAt)}'
                : 'Date N/A',
          ),
        ],
      ),
    );
  }

  // â”€â”€â”€ Declined Card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _declinedCard(HistoryJob job) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5EFF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF212E43).withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: const TextStyle(
                        color: _kTextHead,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${job.propertyTitle} - ${job.city}',
                      style: const TextStyle(
                        color: _kTextMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF15A4A).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.cancel_rounded, color: Color(0xFFF15A4A), size: 13),
                    SizedBox(width: 4),
                    Text(
                      'Declined',
                      style: TextStyle(
                        color: Color(0xFFF15A4A),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),
          Divider(color: const Color(0xFFE5EFF5)),
          const SizedBox(height: 6),

          Row(
            children: [
              _chip(job.category, const Color(0xFFBACBD4).withOpacity(0.2), _kNavy),
              const SizedBox(width: 8),
              _chip(
                job.priority.toUpperCase(),
                _priorityColor(job.priority).withOpacity(0.12),
                _priorityColor(job.priority),
              ),
            ],
          ),

          if (job.renterName.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  color: _kTextMuted,
                  size: 13,
                ),
                const SizedBox(width: 4),
                Text(
                  job.renterName,
                  style: TextStyle(color: _kTextMuted, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                ),
                if (job.renterPhone.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Icon(
                    Icons.phone_outlined,
                    color: _kTextMuted,
                    size: 13,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    job.renterPhone,
                    style: TextStyle(color: _kTextMuted, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                  ),
                ],
              ],
            ),
          ],

          if (job.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFBFF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5EFF5)),
              ),
              child: Text(
                job.description,
                style: TextStyle(
                  color: _kTextHead.withOpacity(0.8),
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          _metaItem(
            Icons.calendar_today_rounded,
            'Assigned: ${_formatDate(job.assignedAt)}',
          ),

          if (job.declineReason.isNotEmpty && job.declineReason != 'null') ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF15A4A).withOpacity(0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF15A4A).withOpacity(0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, color: Color(0xFFF15A4A), size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Reason: ${job.declineReason}',
                      style: TextStyle(
                        color: _kTextHead.withOpacity(0.8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // â”€â”€â”€ Helpers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _metaItem(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: _kTextMuted, size: 13),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: _kTextMuted, fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
    ],
  );

  Widget _chip(String label, Color bg, Color textColor) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: textColor,
        fontSize: 10,
        fontWeight: FontWeight.bold,
        fontFamily: 'Poppins',
      ),
    ),
  );

  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return _kWarning;
      default:
        return _kCyan;
    }
  }

  // "2026-05-06 16:49:11" â†’ "May 6, 2026"
  String _formatDate(String raw) {
    if (raw.isEmpty || raw == 'null') return 'N/A';
    try {
      final dt = AppTimeUtils.parseServerDateTime(raw);
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return raw;
    }
  }
}
