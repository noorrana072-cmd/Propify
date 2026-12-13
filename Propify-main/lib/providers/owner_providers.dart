import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/api_cache_helper.dart';
import 'dart:async';

// -----------------------------------------
// DASHBOARD PROVIDER
// -----------------------------------------
class OwnerDashboardState {
  final bool isLoading;
  final List<double> chartValues;
  final double thisMonth;
  final double totalCollected;
  final double totalPending;
  final double growth;
  final int totalProperties;
  final int occupied;
  final int vacant;
  final int newApplications;
  final int unreadMessages;
  final List<dynamic> recentActivities;

  OwnerDashboardState({
    this.isLoading = true,
    this.chartValues = const [0,0,0,0,0,0,0,0,0,0,0,0],
    this.thisMonth = 0,
    this.totalCollected = 0,
    this.totalPending = 0,
    this.growth = 0,
    this.totalProperties = 0,
    this.occupied = 0,
    this.vacant = 0,
    this.newApplications = 0,
    this.unreadMessages = 0,
    this.recentActivities = const [],
  });

  OwnerDashboardState copyWith({
    bool? isLoading,
    List<double>? chartValues,
    double? thisMonth,
    double? totalCollected,
    double? totalPending,
    double? growth,
    int? totalProperties,
    int? occupied,
    int? vacant,
    int? newApplications,
    int? unreadMessages,
    List<dynamic>? recentActivities,
  }) {
    return OwnerDashboardState(
      isLoading: isLoading ?? this.isLoading,
      chartValues: chartValues ?? this.chartValues,
      thisMonth: thisMonth ?? this.thisMonth,
      totalCollected: totalCollected ?? this.totalCollected,
      totalPending: totalPending ?? this.totalPending,
      growth: growth ?? this.growth,
      totalProperties: totalProperties ?? this.totalProperties,
      occupied: occupied ?? this.occupied,
      vacant: vacant ?? this.vacant,
      newApplications: newApplications ?? this.newApplications,
      unreadMessages: unreadMessages ?? this.unreadMessages,
      recentActivities: recentActivities ?? this.recentActivities,
    );
  }
}

class OwnerDashboardNotifier extends StateNotifier<OwnerDashboardState> {
  Timer? _pollingTimer;

  OwnerDashboardNotifier() : super(OwnerDashboardState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      fetchDashboard();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchDashboard() async {
    if (_pollingTimer == null) _startPolling();
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String ownerId = prefs.getString("user_id") ?? "0";

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "owner_dashboard_$ownerId",
        apiUrl: "${ApiConstants.apiUrl}owner_dashboard",
        queryParameters: {"owner_id": ownerId},
        onData: (data) {
          if (data["status"] == true) {
            final stats = data["stats"];
            final chart = data["chart"];

            List<double> vals = (chart["values"] as List)
                .map((v) => double.tryParse(v.toString()) ?? 0.0)
                .toList();

            state = state.copyWith(
              isLoading: false,
              chartValues: vals,
              thisMonth: double.tryParse(chart["this_month"].toString()) ?? 0,
              totalCollected: double.tryParse(chart["total_collected"].toString()) ?? 0,
              totalPending: double.tryParse(chart["total_pending"].toString()) ?? 0,
              growth: double.tryParse(chart["growth"].toString()) ?? 0,
              totalProperties: stats["total_properties"] ?? 0,
              occupied: stats["occupied"] ?? 0,
              vacant: stats["vacant"] ?? 0,
              newApplications: stats["new_applications"] ?? 0,
            );
          }
        },
        onError: (err) {
          state = state.copyWith(isLoading: false);
        },
      );

      // Fetch unread count
      final res = await http.get(
        Uri.parse('${ApiConstants.apiUrl}owner/notifications/unread-count?user_id=$ownerId'),
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        state = state.copyWith(unreadMessages: d['unread_count'] ?? 0);
      }

      // Fetch recent activities
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "owner_activities_$ownerId",
        apiUrl: "${ApiConstants.apiUrl}owner/notifications",
        queryParameters: {"user_id": ownerId},
        onData: (data) {
          List allActs = data['data'] ?? [];
          allActs = allActs.where((act) {
            final type = (act['type'] ?? '').toString();
            final title = (act['title'] ?? '').toString();
            return type != 'chat_message' && title.toLowerCase() != 'new message';
          }).toList();

          state = state.copyWith(
            recentActivities: allActs.take(3).toList(),
          );
        },
        onError: (err) {},
      );

    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }
}

final ownerDashboardProvider = StateNotifierProvider<OwnerDashboardNotifier, OwnerDashboardState>((ref) {
  return OwnerDashboardNotifier();
});

// -----------------------------------------
// PROPERTIES PROVIDER
// -----------------------------------------
class OwnerPropertiesState {
  final bool isLoading;
  final List<dynamic> properties;
  final String error;

  OwnerPropertiesState({
    this.isLoading = true,
    this.properties = const [],
    this.error = '',
  });

  OwnerPropertiesState copyWith({bool? isLoading, List<dynamic>? properties, String? error}) {
    return OwnerPropertiesState(
      isLoading: isLoading ?? this.isLoading,
      properties: properties ?? this.properties,
      error: error ?? this.error,
    );
  }
}

class OwnerPropertiesNotifier extends StateNotifier<OwnerPropertiesState> {
  Timer? _pollingTimer;

  OwnerPropertiesNotifier() : super(OwnerPropertiesState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      fetchProperties();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchProperties() async {
    if (_pollingTimer == null) _startPolling();
    
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String ownerId = prefs.getString("user_id") ?? "";
    if (ownerId.isEmpty) return;

    if (state.properties.isEmpty) {
      state = state.copyWith(isLoading: true, error: '');
    }

    FormData formData = FormData.fromMap({"owner_id": ownerId});

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "owner_properties_$ownerId",
        apiUrl: "${ApiConstants.apiUrl}owner_properties",
        isPost: true,
        data: formData,
        onData: (data) {
          List<dynamic> props = List.from(data["data"] ?? []);
          props.sort((a, b) => (int.tryParse(b["id"].toString()) ?? 0)
              .compareTo(int.tryParse(a["id"].toString()) ?? 0));
          state = state.copyWith(isLoading: false, properties: props);
        },
        onError: (err) {
          if (state.properties.isEmpty) {
            state = state.copyWith(isLoading: false, error: 'No internet connection and no offline data.');
          } else {
            state = state.copyWith(isLoading: false);
          }
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final ownerPropertiesProvider = StateNotifierProvider<OwnerPropertiesNotifier, OwnerPropertiesState>((ref) {
  return OwnerPropertiesNotifier();
});

// -----------------------------------------
// APPLICATIONS PROVIDER
// -----------------------------------------
class OwnerApplicationsState {
  final bool isLoading;
  final List<dynamic> applications;
  final String error;

  OwnerApplicationsState({
    this.isLoading = true,
    this.applications = const [],
    this.error = '',
  });

  OwnerApplicationsState copyWith({bool? isLoading, List<dynamic>? applications, String? error}) {
    return OwnerApplicationsState(
      isLoading: isLoading ?? this.isLoading,
      applications: applications ?? this.applications,
      error: error ?? this.error,
    );
  }
}

class OwnerApplicationsNotifier extends StateNotifier<OwnerApplicationsState> {
  Timer? _pollingTimer;

  OwnerApplicationsNotifier() : super(OwnerApplicationsState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      fetchApplications();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchApplications() async {
    if (_pollingTimer == null) _startPolling();
    
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String ownerId = prefs.getString("user_id") ?? "";
    if (ownerId.isEmpty) return;

    if (state.applications.isEmpty) {
      state = state.copyWith(isLoading: true, error: '');
    }

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "owner_applications_$ownerId",
        apiUrl: "${ApiConstants.baseUrl}api/owner_applications",
        queryParameters: {"owner_id": ownerId},
        onData: (data) {
          state = state.copyWith(isLoading: false, applications: data["data"] ?? []);
        },
        onError: (err) {
          if (state.applications.isEmpty) {
             state = state.copyWith(isLoading: false, error: 'Failed to load applications.');
          } else {
             state = state.copyWith(isLoading: false);
          }
        }
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void updateApplicationStatusLocal(String applicationId, String status) {
    final updatedList = state.applications.map((app) {
      if (app['id'].toString() == applicationId) {
        return {...app, 'status': status};
      }
      return app;
    }).toList();
    state = state.copyWith(applications: updatedList);
  }
}

final ownerApplicationsProvider = StateNotifierProvider<OwnerApplicationsNotifier, OwnerApplicationsState>((ref) {
  return OwnerApplicationsNotifier();
});
