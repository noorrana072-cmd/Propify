import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/api_cache_helper.dart';
import 'dart:async';
import 'package:flutter/material.dart';

// -----------------------------------------
// VENDOR MODELS
// -----------------------------------------
class JobItem {
  final String assignmentId;
  final String requestId;
  final String title;
  final String priority;
  final String description;
  final String propertyTitle;
  final String propertyAddress;
  final String city;
  final String renterName;
  final String renterPhone;
  final String category;
  final String assignedAt;

  JobItem({
    required this.assignmentId,
    required this.requestId,
    required this.title,
    required this.priority,
    required this.description,
    required this.propertyTitle,
    required this.propertyAddress,
    required this.city,
    required this.renterName,
    required this.renterPhone,
    required this.category,
    required this.assignedAt,
  });

  factory JobItem.fromJson(Map<String, dynamic> j) => JobItem(
    assignmentId: j['assignment_id']?.toString() ?? '',
    requestId: j['request_id']?.toString() ?? '',
    title: j['title'] ?? '',
    priority: j['priority'] ?? 'low',
    description: j['description'] ?? '',
    propertyTitle: j['property_title'] ?? '',
    propertyAddress: j['property_address'] ?? '',
    city: j['city'] ?? '',
    renterName: j['renter_name'] ?? '',
    renterPhone: j['renter_phone'] ?? '',
    category: j['category'] ?? '',
    assignedAt: j['assigned_at'] ?? '',
  );
}

class ActiveJob {
  final int assignmentId;
  final String title;
  final String location;
  final String status;
  final String startedAt;
  final String renterName;
  final String renterPhone;

  ActiveJob({
    required this.assignmentId,
    required this.title,
    required this.location,
    required this.status,
    required this.startedAt,
    required this.renterName,
    required this.renterPhone,
  });

  factory ActiveJob.fromJson(Map<String, dynamic> j) => ActiveJob(
    assignmentId: int.tryParse(j['assignment_id'].toString()) ?? 0,
    title: j['title'] ?? 'No Title',
    location: j['property_title'] ?? 'No Location',
    status: j['assignment_status'] ?? 'accepted',
    startedAt: j['started_at'] ?? '',
    renterName: j['renter_name'] ?? '',
    renterPhone: j['renter_phone'] ?? '',
  );
}

class HistoryJob {
  final String title;
  final String propertyTitle;
  final String city;
  final String priority;
  final String category;
  final String completedAt;
  final String assignedAt;
  final String declineReason;
  final String description;
  final String renterName;
  final String renterPhone;

  HistoryJob({
    required this.title,
    required this.propertyTitle,
    required this.city,
    required this.priority,
    required this.category,
    required this.completedAt,
    required this.assignedAt,
    required this.declineReason,
    required this.description,
    required this.renterName,
    required this.renterPhone,
  });

  factory HistoryJob.fromJson(Map<String, dynamic> j) => HistoryJob(
    title: j['title'] ?? 'No Title',
    propertyTitle: j['property_title'] ?? 'No Property',
    city: j['city'] ?? '',
    priority: j['priority'] ?? 'low',
    category: j['category'] ?? '',
    completedAt: j['completed_at'] ?? '',
    assignedAt: j['assigned_at'] ?? '',
    declineReason: j['notes'] ?? '',
    description: j['description'] ?? '',
    renterName: j['renter_name'] ?? '',
    renterPhone: j['renter_phone'] ?? '',
  );
}

// -----------------------------------------
// VENDOR DASHBOARD STATE & PROVIDER
// -----------------------------------------
class VendorDashboardState {
  final bool isLoading;
  final String? error;
  final int newJobs;
  final int inProgress;
  final int completed;
  final List<JobItem> newJobsList;

  VendorDashboardState({
    this.isLoading = true,
    this.error,
    this.newJobs = 0,
    this.inProgress = 0,
    this.completed = 0,
    this.newJobsList = const [],
  });

  VendorDashboardState copyWith({
    bool? isLoading,
    String? error,
    int? newJobs,
    int? inProgress,
    int? completed,
    List<JobItem>? newJobsList,
  }) {
    return VendorDashboardState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      newJobs: newJobs ?? this.newJobs,
      inProgress: inProgress ?? this.inProgress,
      completed: completed ?? this.completed,
      newJobsList: newJobsList ?? this.newJobsList,
    );
  }
}

class VendorDashboardNotifier extends StateNotifier<VendorDashboardState> {
  Timer? _pollingTimer;
  String? _lastVendorId;

  VendorDashboardNotifier() : super(VendorDashboardState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_lastVendorId != null) {
        fetchDashboard(_lastVendorId!);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchDashboard(String vendorId) async {
    _lastVendorId = vendorId;
    if (_pollingTimer == null) _startPolling();
    
    if (state.newJobsList.isEmpty) {
      state = state.copyWith(isLoading: true, error: null);
    }
    final url = "${ApiConstants.apiUrl}vendor/dashboard?vendor_id=$vendorId";

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "vendor_dashboard_$vendorId",
        apiUrl: url,
        onData: (data) {
          if (data['status'] == true) {
            final stats = data['stats'] ?? {};
            state = state.copyWith(
              isLoading: false,
              newJobs: int.tryParse(stats['new_jobs']?.toString() ?? '0') ?? 0,
              inProgress: int.tryParse(stats['in_progress']?.toString() ?? '0') ?? 0,
              completed: int.tryParse(stats['completed']?.toString() ?? '0') ?? 0,
              newJobsList: (data['new_jobs'] as List? ?? [])
                  .map((j) => JobItem.fromJson(j))
                  .toList(),
            );
          } else {
            state = state.copyWith(isLoading: false, error: data['message'] ?? 'Server error.');
          }
        },
        onError: (err) {
          state = state.copyWith(isLoading: false, error: 'Connection failed. Check internet.');
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Connection failed.');
    }
  }

  Future<void> refreshDashboard(String vendorId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove("vendor_dashboard_$vendorId");
    await fetchDashboard(vendorId);
  }
}

final vendorDashboardProvider =
    StateNotifierProvider<VendorDashboardNotifier, VendorDashboardState>((ref) {
  return VendorDashboardNotifier();
});

// -----------------------------------------
// VENDOR ACTIVE JOBS STATE & PROVIDER
// -----------------------------------------
class VendorActiveJobsState {
  final bool isLoading;
  final String? error;
  final List<ActiveJob> inProgress;
  final List<ActiveJob> accepted;

  VendorActiveJobsState({
    this.isLoading = true,
    this.error,
    this.inProgress = const [],
    this.accepted = const [],
  });

  VendorActiveJobsState copyWith({
    bool? isLoading,
    String? error,
    List<ActiveJob>? inProgress,
    List<ActiveJob>? accepted,
  }) {
    return VendorActiveJobsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      inProgress: inProgress ?? this.inProgress,
      accepted: accepted ?? this.accepted,
    );
  }
}

class VendorActiveJobsNotifier extends StateNotifier<VendorActiveJobsState> {
  Timer? _pollingTimer;
  String? _lastVendorId;

  VendorActiveJobsNotifier() : super(VendorActiveJobsState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_lastVendorId != null) {
        fetchActiveJobs(_lastVendorId!);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchActiveJobs(String vendorId) async {
    _lastVendorId = vendorId;
    if (_pollingTimer == null) _startPolling();
    
    if (state.inProgress.isEmpty && state.accepted.isEmpty) {
      state = state.copyWith(isLoading: true, error: null);
    }
    final url = "${ApiConstants.apiUrl}vendor/dashboard?vendor_id=$vendorId";

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "vendor_active_jobs_$vendorId",
        apiUrl: url,
        onData: (data) {
          if (data['status'] == true) {
            final all = (data['active_jobs'] as List? ?? [])
                .map((j) => ActiveJob.fromJson(j))
                .toList();
            state = state.copyWith(
              isLoading: false,
              inProgress: all.where((j) => j.status == 'in_progress').toList(),
              accepted: all.where((j) => j.status != 'in_progress').toList(),
            );
          } else {
            state = state.copyWith(isLoading: false, error: data['message'] ?? 'Server error.');
          }
        },
        onError: (err) {
          state = state.copyWith(isLoading: false, error: 'Connection failed. Check internet.');
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Connection failed.');
    }
  }

  Future<void> refreshActiveJobs(String vendorId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove("vendor_active_jobs_$vendorId");
    await fetchActiveJobs(vendorId);
  }

  Future<bool> updateJobStatus({
    required String vendorId,
    required int assignmentId,
    required String status,
    required BuildContext context,
  }) async {
    final url = Uri.parse("${ApiConstants.apiUrl}vendor/update-job");
    try {
      final res = await http.post(
        url,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'assignment_id': assignmentId.toString(),
          'vendor_id': vendorId,
          'status': status,
        },
      ).timeout(const Duration(seconds: 30));

      final data = jsonDecode(res.body);
      if (data['status'] == true) {
        final label = status == 'in_progress' ? 'Job Started' : 'Job Completed';
        final color = status == 'in_progress' ? const Color(0xFFF59E0B) : const Color(0xFF22C55E);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(label, style: const TextStyle(fontFamily: 'Poppins')),
            backgroundColor: color,
            behavior: SnackBarBehavior.floating,
          ),
        );
        await refreshActiveJobs(vendorId);
        return true;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data['message'] ?? 'Update failed', style: const TextStyle(fontFamily: 'Poppins')),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e', style: const TextStyle(fontFamily: 'Poppins')),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return false;
  }
}

final vendorActiveJobsProvider =
    StateNotifierProvider<VendorActiveJobsNotifier, VendorActiveJobsState>((ref) {
  return VendorActiveJobsNotifier();
});

// -----------------------------------------
// VENDOR JOB HISTORY STATE & PROVIDER
// -----------------------------------------
class VendorJobHistoryState {
  final bool isLoading;
  final String? error;
  final List<HistoryJob> completed;
  final List<HistoryJob> declined;

  VendorJobHistoryState({
    this.isLoading = true,
    this.error,
    this.completed = const [],
    this.declined = const [],
  });

  VendorJobHistoryState copyWith({
    bool? isLoading,
    String? error,
    List<HistoryJob>? completed,
    List<HistoryJob>? declined,
  }) {
    return VendorJobHistoryState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      completed: completed ?? this.completed,
      declined: declined ?? this.declined,
    );
  }
}

class VendorJobHistoryNotifier extends StateNotifier<VendorJobHistoryState> {
  Timer? _pollingTimer;
  String? _lastVendorId;

  VendorJobHistoryNotifier() : super(VendorJobHistoryState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_lastVendorId != null) {
        fetchHistory(_lastVendorId!);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchHistory(String vendorId) async {
    _lastVendorId = vendorId;
    if (_pollingTimer == null) _startPolling();
    
    if (state.completed.isEmpty && state.declined.isEmpty) {
      state = state.copyWith(isLoading: true, error: null);
    }
    final url = "${ApiConstants.apiUrl}vendor/job-history?vendor_id=$vendorId";

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "vendor_job_history_$vendorId",
        apiUrl: url,
        onData: (data) {
          if (data['status'] == true) {
            final rawHistory = data['history'] as List? ?? [];
            final compList = rawHistory
                .where((j) => j['assignment_status']?.toString().toLowerCase() == 'completed')
                .map((j) => HistoryJob.fromJson(j))
                .toList();
            final decList = rawHistory
                .where((j) => j['assignment_status']?.toString().toLowerCase() == 'declined')
                .map((j) => HistoryJob.fromJson(j))
                .toList();

            state = state.copyWith(
              isLoading: false,
              completed: compList,
              declined: decList,
            );
          } else {
            state = state.copyWith(isLoading: false, error: data['message'] ?? 'Server error.');
          }
        },
        onError: (err) {
          state = state.copyWith(isLoading: false, error: 'Connection failed. Check internet.');
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Connection failed.');
    }
  }

  Future<void> refreshHistory(String vendorId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove("vendor_job_history_$vendorId");
    await fetchHistory(vendorId);
  }
}

final vendorJobHistoryProvider =
    StateNotifierProvider<VendorJobHistoryNotifier, VendorJobHistoryState>((ref) {
  return VendorJobHistoryNotifier();
});
