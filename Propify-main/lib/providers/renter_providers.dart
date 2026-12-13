import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/utils/api_cache_helper.dart';
import 'dart:async';

// ─────────────────────────────────────────────────────────────
// RENTER PROPERTIES PROVIDER
// ─────────────────────────────────────────────────────────────
class RenterPropertiesState {
  final bool isLoading;
  final List<dynamic> properties;
  final String error;

  const RenterPropertiesState({
    this.isLoading = true,
    this.properties = const [],
    this.error = '',
  });

  RenterPropertiesState copyWith({
    bool? isLoading,
    List<dynamic>? properties,
    String? error,
  }) {
    return RenterPropertiesState(
      isLoading: isLoading ?? this.isLoading,
      properties: properties ?? this.properties,
      error: error ?? this.error,
    );
  }
}

class RenterPropertiesNotifier extends StateNotifier<RenterPropertiesState> {
  Timer? _pollingTimer;

  RenterPropertiesNotifier() : super(const RenterPropertiesState());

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
    
    if (state.properties.isEmpty) {
      state = state.copyWith(isLoading: true, error: '');
    }

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: 'renter_properties_cache',
        apiUrl: '${ApiConstants.apiUrl}renter_properties',
        onData: (data) {
          List<dynamic> loaded = List.from(data['data'] ?? (data is List ? data : []));
          loaded.sort(
            (a, b) => (int.tryParse(b['id'].toString()) ?? 0)
                .compareTo(int.tryParse(a['id'].toString()) ?? 0),
          );
          state = state.copyWith(isLoading: false, properties: loaded);
        },
        onError: (err) {
          if (state.properties.isEmpty) {
            state = state.copyWith(
              isLoading: false,
              error: 'Failed to load properties.',
            );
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

final renterPropertiesProvider =
    StateNotifierProvider<RenterPropertiesNotifier, RenterPropertiesState>(
  (ref) => RenterPropertiesNotifier(),
);

// ─────────────────────────────────────────────────────────────
// RENTER APPLICATIONS PROVIDER
// ─────────────────────────────────────────────────────────────
class RenterApplicationsState {
  final bool isLoading;
  final List<dynamic> applications;
  final String error;

  const RenterApplicationsState({
    this.isLoading = true,
    this.applications = const [],
    this.error = '',
  });

  RenterApplicationsState copyWith({
    bool? isLoading,
    List<dynamic>? applications,
    String? error,
  }) {
    return RenterApplicationsState(
      isLoading: isLoading ?? this.isLoading,
      applications: applications ?? this.applications,
      error: error ?? this.error,
    );
  }
}

class RenterApplicationsNotifier
    extends StateNotifier<RenterApplicationsState> {
  Timer? _pollingTimer;
  String? _lastRenterId;

  RenterApplicationsNotifier() : super(const RenterApplicationsState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_lastRenterId != null) {
        fetchApplications(_lastRenterId!);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchApplications(String renterId) async {
    _lastRenterId = renterId;
    if (_pollingTimer == null) _startPolling();
    
    if (state.applications.isEmpty) {
      state = state.copyWith(isLoading: true, error: '');
    }

    final url = '${ApiConstants.apiUrl}my_applications?renter_id=$renterId';

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: 'my_applications_$renterId',
        apiUrl: url,
        onData: (data) {
          List apps = [];
          if (data is List) {
            apps = data;
          } else if (data['data'] != null && data['data'] is List) {
            apps = data['data'];
          } else if (data['applications'] != null &&
              data['applications'] is List) {
            apps = data['applications'];
          }
          state = state.copyWith(isLoading: false, applications: apps);
        },
        onError: (err) {
          if (state.applications.isEmpty) {
            state = state.copyWith(
              isLoading: false,
              error: 'Failed to load applications.',
            );
          } else {
            state = state.copyWith(isLoading: false);
          }
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Force-refresh: clears cache then re-fetches
  Future<void> refreshApplications(String renterId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('my_applications_$renterId');
    state = state.copyWith(isLoading: true);
    await fetchApplications(renterId);
  }
}

final renterApplicationsProvider = StateNotifierProvider<
    RenterApplicationsNotifier, RenterApplicationsState>(
  (ref) => RenterApplicationsNotifier(),
);

// ─────────────────────────────────────────────────────────────
// RENTER PAYMENTS PROVIDER
// ─────────────────────────────────────────────────────────────
class RenterPaymentsState {
  final bool isLoading;
  final Map<String, dynamic>? currentDue;
  final List<dynamic> paymentHistory;
  final String error;

  const RenterPaymentsState({
    this.isLoading = true,
    this.currentDue,
    this.paymentHistory = const [],
    this.error = '',
  });

  RenterPaymentsState copyWith({
    bool? isLoading,
    Map<String, dynamic>? currentDue,
    bool clearCurrentDue = false,
    List<dynamic>? paymentHistory,
    String? error,
  }) {
    return RenterPaymentsState(
      isLoading: isLoading ?? this.isLoading,
      currentDue: clearCurrentDue ? null : (currentDue ?? this.currentDue),
      paymentHistory: paymentHistory ?? this.paymentHistory,
      error: error ?? this.error,
    );
  }
}

class RenterPaymentsNotifier extends StateNotifier<RenterPaymentsState> {
  Timer? _pollingTimer;
  String? _lastRenterId;
  int? _lastPropertyId;

  RenterPaymentsNotifier() : super(const RenterPaymentsState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_lastRenterId != null) {
        fetchPayments(_lastRenterId!, propertyId: _lastPropertyId);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchPayments(String renterId, {int? propertyId}) async {
    _lastRenterId = renterId;
    _lastPropertyId = propertyId;
    if (_pollingTimer == null) _startPolling();
    
    if (state.currentDue == null && state.paymentHistory.isEmpty) {
      state = state.copyWith(isLoading: true, error: '');
    }

    var url = '${ApiConstants.apiUrl}renter_payments?renter_id=$renterId';
    if (propertyId != null) {
      url += '&property_id=$propertyId';
    }

    // Cache key should be specific to property if passed
    final cacheKey = propertyId != null ? 'renter_payments_${renterId}_$propertyId' : 'renter_payments_$renterId';

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: cacheKey,
        apiUrl: url,
        onData: (data) {
          if (data['status'] == true) {
            final due = data['current_due'];
            state = state.copyWith(
              isLoading: false,
              currentDue: due != null ? Map<String, dynamic>.from(due) : null,
              clearCurrentDue: due == null,
              paymentHistory: data['payment_history'] ?? [],
            );
          } else {
            state = state.copyWith(isLoading: false, clearCurrentDue: true);
          }
        },
        onError: (err) {
          state = state.copyWith(isLoading: false);
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refreshPayments(String renterId, {int? propertyId}) async {
    final cacheKey = propertyId != null ? 'renter_payments_${renterId}_$propertyId' : 'renter_payments_$renterId';
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(cacheKey);
    state = state.copyWith(isLoading: true);
    await fetchPayments(renterId, propertyId: propertyId);
  }
}

final renterPaymentsProvider =
    StateNotifierProvider<RenterPaymentsNotifier, RenterPaymentsState>(
  (ref) => RenterPaymentsNotifier(),
);

// ─────────────────────────────────────────────────────────────
// RENTER USER INFO PROVIDER (userId + notifications)
// ─────────────────────────────────────────────────────────────
class RenterUserState {
  final String? userId;
  final bool isLoaded;
  final int unreadCount;

  const RenterUserState({
    this.userId,
    this.isLoaded = false,
    this.unreadCount = 0,
  });

  RenterUserState copyWith({
    String? userId,
    bool? isLoaded,
    int? unreadCount,
  }) {
    return RenterUserState(
      userId: userId ?? this.userId,
      isLoaded: isLoaded ?? this.isLoaded,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}

class RenterUserNotifier extends StateNotifier<RenterUserState> {
  RenterUserNotifier() : super(const RenterUserState());

  Future<void> init() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('user_id');
    final unread = prefs.getInt('unread_notifications') ?? 0;
    state = RenterUserState(userId: uid, isLoaded: true, unreadCount: unread);
  }

  Future<void> refreshUnreadCount() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final unread = prefs.getInt('unread_notifications') ?? 0;
    state = state.copyWith(unreadCount: unread);
  }
}

final renterUserProvider =
    StateNotifierProvider<RenterUserNotifier, RenterUserState>(
  (ref) => RenterUserNotifier(),
);

// ─────────────────────────────────────────────────────────────
// RENTER DASHBOARD PROVIDER (assigned properties)
// ─────────────────────────────────────────────────────────────
class RenterDashboardState {
  final bool isLoading;
  final List<dynamic> properties;
  final String error;

  const RenterDashboardState({
    this.isLoading = true,
    this.properties = const [],
    this.error = '',
  });

  RenterDashboardState copyWith({
    bool? isLoading,
    List<dynamic>? properties,
    String? error,
  }) {
    return RenterDashboardState(
      isLoading: isLoading ?? this.isLoading,
      properties: properties ?? this.properties,
      error: error ?? this.error,
    );
  }
}

class RenterDashboardNotifier extends StateNotifier<RenterDashboardState> {
  Timer? _pollingTimer;
  String? _lastRenterId;

  RenterDashboardNotifier() : super(const RenterDashboardState());

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_lastRenterId != null) {
        fetchDashboard(_lastRenterId!);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchDashboard(String renterId) async {
    _lastRenterId = renterId;
    if (_pollingTimer == null) _startPolling();
    
    if (state.properties.isEmpty) {
      state = state.copyWith(isLoading: true, error: '');
    }

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: 'renter_home_$renterId',
        apiUrl: '${ApiConstants.apiUrl}renter_dashboard',
        queryParameters: {'renter_id': renterId},
        onData: (data) {
          if (data['status'] == true) {
            state = state.copyWith(
              isLoading: false,
              properties: data['properties'] ?? [],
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
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refreshDashboard(String renterId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('renter_home_$renterId');
    state = state.copyWith(isLoading: true);
    await fetchDashboard(renterId);
  }
}

final renterDashboardProvider =
    StateNotifierProvider<RenterDashboardNotifier, RenterDashboardState>(
  (ref) => RenterDashboardNotifier(),
);
