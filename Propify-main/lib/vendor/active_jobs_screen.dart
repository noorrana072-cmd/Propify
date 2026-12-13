import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/vendor_providers.dart';
import 'package:propify/api_constants.dart';
import 'vendor_bottom_nav.dart';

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
class ActiveJobsScreen extends ConsumerStatefulWidget {
  final String vendorId;
  const ActiveJobsScreen({super.key, required this.vendorId});

  @override
  ConsumerState<ActiveJobsScreen> createState() => _ActiveJobsScreenState();
}

class _ActiveJobsScreenState extends ConsumerState<ActiveJobsScreen> {

  // loadingMap: assignmentId -> bool  (which card's button is spinning)
  final Map<int, bool> _loadingMap = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance();
      final vendorId = prefs.getString('user_id') ?? widget.vendorId;
      ref.read(vendorActiveJobsProvider.notifier).fetchActiveJobs(vendorId);
    });
  }

  // â”€â”€â”€ Fetch â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _fetchActiveJobs() async {
    final prefs = await SharedPreferences.getInstance();
    final vendorId = prefs.getString('user_id') ?? widget.vendorId;
    await ref.read(vendorActiveJobsProvider.notifier).refreshActiveJobs(vendorId);
  }

  // â”€â”€â”€ Update Job (start / complete) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _updateJob(int assignmentId, String status) async {
    setState(() => _loadingMap[assignmentId] = true);
    final prefs = await SharedPreferences.getInstance();
    final vendorId = prefs.getString('user_id') ?? widget.vendorId;

    await ref.read(vendorActiveJobsProvider.notifier).updateJobStatus(
      vendorId: vendorId,
      assignmentId: assignmentId,
      status: status,
      context: context,
    );

    if (mounted) setState(() => _loadingMap[assignmentId] = false);
  }

  // â”€â”€â”€ Build â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      bottomNavigationBar: const VendorBottomNavBar(currentIndex: 1),
    );
  }

  Widget _buildHeader() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(20),
        bottomRight: Radius.circular(20),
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
                'Active Jobs',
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

  Widget _buildBody() {
    final state = ref.watch(vendorActiveJobsProvider);

    if (state.isLoading && state.inProgress.isEmpty && state.accepted.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: _kNavy));
    }
    if (state.error != null && state.inProgress.isEmpty && state.accepted.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.grey, size: 48),
            const SizedBox(height: 12),
            Text(state.error!, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchActiveJobs,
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

    if (state.inProgress.isEmpty && state.accepted.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bolt, color: _kTextMuted.withOpacity(0.4), size: 60),
            const SizedBox(height: 12),
            const Text(
              'No active jobs right now',
              style: TextStyle(color: _kTextHead, fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _kNavy,
      backgroundColor: Colors.white,
      onRefresh: _fetchActiveJobs,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (state.inProgress.isNotEmpty) ...[
            _sectionLabel('IN PROGRESS', _kWarning),
            const SizedBox(height: 10),
            ...state.inProgress.map((j) => _inProgressCard(j)),
            const SizedBox(height: 20),
          ],
          if (state.accepted.isNotEmpty) ...[
            _sectionLabel('ACCEPTED - NOT STARTED', _kNavy),
            const SizedBox(height: 10),
            ...state.accepted.map((j) => _acceptedCard(j)),
          ],
        ],
      ),
    );
  }

  Widget _sectionLabel(String label, Color color) => Row(
    children: [
      Container(
        width: 3,
        height: 14,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
          fontFamily: 'Poppins',
        ),
      ),
    ],
  );

  Widget _inProgressCard(ActiveJob job) {
    final isLoading = _loadingMap[job.assignmentId] ?? false;
    return _jobCard(
      job: job,
      statusLabel: 'In Progress',
      statusColor: _kWarning,
      actionLabel: 'Mark Complete',
      actionColor: _kSuccess,
      startedAt: job.startedAt,
      isLoading: isLoading,
      onAction: () => _updateJob(job.assignmentId, 'completed'),
    );
  }

  Widget _acceptedCard(ActiveJob job) {
    final isLoading = _loadingMap[job.assignmentId] ?? false;
    return _jobCard(
      job: job,
      statusLabel: 'Accepted',
      statusColor: _kNavy,
      actionLabel: 'Start Work',
      actionColor: _kWarning,
      isLoading: isLoading,
      onAction: () => _updateJob(job.assignmentId, 'in_progress'),
    );
  }

  Widget _jobCard({
    required ActiveJob job,
    required String statusLabel,
    required Color statusColor,
    required String actionLabel,
    required Color actionColor,
    String? startedAt,
    required bool isLoading,
    required VoidCallback onAction,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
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
          // Status chip + title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withOpacity(0.3)),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            job.title,
            style: const TextStyle(
              color: _kTextHead,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'Poppins',
            ),
          ),
          Text(
            job.location,
            style: const TextStyle(color: _kTextMuted, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
          ),

          if (job.renterName.isNotEmpty) ...[
            const SizedBox(height: 8),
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

          if (startedAt != null && startedAt.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Started: $startedAt',
              style: TextStyle(color: _kTextMuted.withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
            ),
          ],

          const SizedBox(height: 14),
          _actionButton(actionLabel, actionColor, isLoading, onAction),
        ],
      ),
    );
  }

  Widget _actionButton(
    String label,
    Color color,
    bool loading,
    VoidCallback onTap,
  ) => GestureDetector(
    onTap: loading ? null : onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: loading
          ? const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          : Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
                fontFamily: 'Poppins',
              ),
            ),
    ),
  );
}
