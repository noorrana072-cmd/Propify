import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/api_cache_helper.dart';
import 'dart:async';
import 'package:flutter/material.dart';

// -----------------------------------------
// MANAGER DASHBOARD PROVIDER
// -----------------------------------------
class ManagerDashboardState {
  final bool isLoading;
  final int assignedProperties;
  final int pendingRent;
  final int maintenanceJobs;
  final int unreadMessages;
  final List<dynamic> activityFeed;

  ManagerDashboardState({
    this.isLoading = true,
    this.assignedProperties = 0,
    this.pendingRent = 0,
    this.maintenanceJobs = 0,
    this.unreadMessages = 0,
    this.activityFeed = const [],
  });

  ManagerDashboardState copyWith({
    bool? isLoading,
    int? assignedProperties,
    int? pendingRent,
    int? maintenanceJobs,
    int? unreadMessages,
    List<dynamic>? activityFeed,
  }) {
    return ManagerDashboardState(
      isLoading: isLoading ?? this.isLoading,
      assignedProperties: assignedProperties ?? this.assignedProperties,
      pendingRent: pendingRent ?? this.pendingRent,
      maintenanceJobs: maintenanceJobs ?? this.maintenanceJobs,
      unreadMessages: unreadMessages ?? this.unreadMessages,
      activityFeed: activityFeed ?? this.activityFeed,
    );
  }
}

class ManagerDashboardNotifier extends StateNotifier<ManagerDashboardState> {
  Timer? _pollingTimer;
  String? _lastManagerId;

  ManagerDashboardNotifier() : super(ManagerDashboardState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_lastManagerId != null) {
        fetchDashboard(_lastManagerId!);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchDashboard(String managerId) async {
    _lastManagerId = managerId;
    if (_pollingTimer == null) _startPolling();
    
    if (state.activityFeed.isEmpty) {
      state = state.copyWith(isLoading: true);
    }
    final url = "${ApiConstants.apiUrl}manager_dashboard?manager_id=$managerId";

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: 'manager_dashboard_$managerId',
        apiUrl: url,
        onData: (data) {
          state = state.copyWith(
            isLoading: false,
            assignedProperties: data['data']['assigned_properties'] ?? 0,
            pendingRent: data['data']['pending_rent'] ?? 0,
            maintenanceJobs: data['data']['maintenance_jobs'] ?? 0,
            unreadMessages: data['data']['unread_messages'] ?? 0,
            activityFeed: data['data']['activity_feed'] ?? [],
          );
        },
        onError: (err) {
          state = state.copyWith(isLoading: false);
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> refreshDashboard(String managerId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('manager_dashboard_$managerId');
    await fetchDashboard(managerId);
  }

  void setUnreadMessages(int count) {
    state = state.copyWith(unreadMessages: count);
  }
}

final managerDashboardProvider =
    StateNotifierProvider<ManagerDashboardNotifier, ManagerDashboardState>((ref) {
  return ManagerDashboardNotifier();
});

// -----------------------------------------
// MANAGER PROPERTIES PROVIDER
// -----------------------------------------
class ManagerPropertiesState {
  final bool isLoading;
  final List<dynamic> pendingRequests;
  final List<dynamic> activeProperties;
  final int total;
  final int active;
  final int pending;

  ManagerPropertiesState({
    this.isLoading = true,
    this.pendingRequests = const [],
    this.activeProperties = const [],
    this.total = 0,
    this.active = 0,
    this.pending = 0,
  });

  ManagerPropertiesState copyWith({
    bool? isLoading,
    List<dynamic>? pendingRequests,
    List<dynamic>? activeProperties,
    int? total,
    int? active,
    int? pending,
  }) {
    return ManagerPropertiesState(
      isLoading: isLoading ?? this.isLoading,
      pendingRequests: pendingRequests ?? this.pendingRequests,
      activeProperties: activeProperties ?? this.activeProperties,
      total: total ?? this.total,
      active: active ?? this.active,
      pending: pending ?? this.pending,
    );
  }
}

class ManagerPropertiesNotifier extends StateNotifier<ManagerPropertiesState> {
  Timer? _pollingTimer;
  String? _lastManagerId;

  ManagerPropertiesNotifier() : super(ManagerPropertiesState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_lastManagerId != null) {
        fetchProperties(_lastManagerId!);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchProperties(String managerId) async {
    _lastManagerId = managerId;
    if (_pollingTimer == null) _startPolling();
    
    if (state.pendingRequests.isEmpty && state.activeProperties.isEmpty) {
      state = state.copyWith(isLoading: true);
    }
    final url = "${ApiConstants.apiUrl}assigned_properties?manager_id=$managerId";

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "manager_properties_$managerId",
        apiUrl: url,
        onData: (data) {
          if (data["status"] == true) {
            state = state.copyWith(
              isLoading: false,
              pendingRequests: List.from((data['pending_requests'] ?? []).reversed),
              activeProperties: List.from((data['active_properties'] ?? []).reversed),
              total: data['counts']['total'] ?? 0,
              active: data['counts']['active'] ?? 0,
              pending: data['counts']['pending'] ?? 0,
            );
          } else {
            state = state.copyWith(isLoading: false);
          }
        },
        onError: (err) {
          state = state.copyWith(isLoading: false);
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> refreshProperties(String managerId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove("manager_properties_$managerId");
    await fetchProperties(managerId);
  }

  Future<void> acceptAssignment(String managerId, String assignmentId, BuildContext context) async {
    var url = Uri.parse("${ApiConstants.apiUrl}assignments_accept");
    try {
      var response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json"
        },
        body: jsonEncode({
          "assignment_id": assignmentId,
          "manager_id": managerId
        }),
      );

      var data = jsonDecode(response.body);
      if (data["status"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Assignment Accepted")),
        );
        await refreshProperties(managerId);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  Future<void> declineAssignment(String managerId, String assignmentId, BuildContext context) async {
    var url = Uri.parse("${ApiConstants.apiUrl}assignments_decline");
    try {
      var response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json"
        },
        body: jsonEncode({
          "assignment_id": assignmentId,
          "manager_id": managerId
        }),
      );

      var data = jsonDecode(response.body);
      if (data["status"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Assignment Declined")),
        );
        await refreshProperties(managerId);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }
}

final managerPropertiesProvider =
    StateNotifierProvider<ManagerPropertiesNotifier, ManagerPropertiesState>((ref) {
  return ManagerPropertiesNotifier();
});

// -----------------------------------------
// MANAGER RENT PROVIDER
// -----------------------------------------
class ManagerRentState {
  final bool isLoading;
  final Map<String, dynamic> summary;
  final List<dynamic> renters;
  final Map<String, dynamic> counts;

  ManagerRentState({
    this.isLoading = true,
    this.summary = const {},
    this.renters = const [],
    this.counts = const {},
  });

  ManagerRentState copyWith({
    bool? isLoading,
    Map<String, dynamic>? summary,
    List<dynamic>? renters,
    Map<String, dynamic>? counts,
  }) {
    return ManagerRentState(
      isLoading: isLoading ?? this.isLoading,
      summary: summary ?? this.summary,
      renters: renters ?? this.renters,
      counts: counts ?? this.counts,
    );
  }
}

class ManagerRentNotifier extends StateNotifier<ManagerRentState> {
  Timer? _pollingTimer;
  String? _lastManagerId;

  ManagerRentNotifier() : super(ManagerRentState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_lastManagerId != null) {
        fetchRentData(_lastManagerId!);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchRentData(String managerId) async {
    _lastManagerId = managerId;
    if (_pollingTimer == null) _startPolling();
    
    if (state.renters.isEmpty) {
      state = state.copyWith(isLoading: true);
    }
    final url = "${ApiConstants.apiUrl}manager/rent-collection?manager_id=$managerId";

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "manager_rent_collection_$managerId",
        apiUrl: url,
        onData: (data) {
          state = state.copyWith(
            isLoading: false,
            summary: Map<String, dynamic>.from(data["summary"] ?? {}),
            renters: data["renters"] ?? [],
            counts: Map<String, dynamic>.from(data["counts"] ?? {}),
          );
        },
        onError: (err) {
          state = state.copyWith(isLoading: false);
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> refreshRentData(String managerId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove("manager_rent_collection_$managerId");
    await fetchRentData(managerId);
  }
}

final managerRentProvider =
    StateNotifierProvider<ManagerRentNotifier, ManagerRentState>((ref) {
  return ManagerRentNotifier();
});

// -----------------------------------------
// MANAGER MAINTENANCE PROVIDER
// -----------------------------------------
class ManagerMaintenanceState {
  final bool isLoading;
  final List<dynamic> jobs;
  final int openCount;
  final int inProgressCount;
  final int completedCount;

  ManagerMaintenanceState({
    this.isLoading = true,
    this.jobs = const [],
    this.openCount = 0,
    this.inProgressCount = 0,
    this.completedCount = 0,
  });

  ManagerMaintenanceState copyWith({
    bool? isLoading,
    List<dynamic>? jobs,
    int? openCount,
    int? inProgressCount,
    int? completedCount,
  }) {
    return ManagerMaintenanceState(
      isLoading: isLoading ?? this.isLoading,
      jobs: jobs ?? this.jobs,
      openCount: openCount ?? this.openCount,
      inProgressCount: inProgressCount ?? this.inProgressCount,
      completedCount: completedCount ?? this.completedCount,
    );
  }
}

class ManagerMaintenanceNotifier extends StateNotifier<ManagerMaintenanceState> {
  Timer? _pollingTimer;
  String? _lastManagerId;

  ManagerMaintenanceNotifier() : super(ManagerMaintenanceState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_lastManagerId != null) {
        fetchJobs(_lastManagerId!);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchJobs(String managerId) async {
    _lastManagerId = managerId;
    if (_pollingTimer == null) _startPolling();
    
    if (state.jobs.isEmpty) {
      state = state.copyWith(isLoading: true);
    }
    final url = "${ApiConstants.apiUrl}manager/maintenance?manager_id=$managerId";

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "manager_maintenance_$managerId",
        apiUrl: url,
        onData: (res) {
          if (res["status"] == true) {
            List data = res["data"] ?? [];

            // Sort by ID descending so that recent issues show up at the top
            data.sort((a, b) {
              final aId = int.tryParse(a["id"]?.toString() ?? "") ?? 0;
              final bId = int.tryParse(b["id"]?.toString() ?? "") ?? 0;
              return bId.compareTo(aId);
            });

            state = state.copyWith(
              isLoading: false,
              jobs: data,
              openCount: data.where((j) => j["status"] == "open").length,
              inProgressCount: data.where((j) => j["status"] == "in_progress").length,
              completedCount: data.where((j) => j["status"] == "completed" || j["status"] == "resolved").length,
            );
          } else {
            state = state.copyWith(isLoading: false);
          }
        },
        onError: (err) {
          state = state.copyWith(isLoading: false);
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> refreshJobs(String managerId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove("manager_maintenance_$managerId");
    await fetchJobs(managerId);
  }
}

final managerMaintenanceProvider =
    StateNotifierProvider<ManagerMaintenanceNotifier, ManagerMaintenanceState>((ref) {
  return ManagerMaintenanceNotifier();
});
