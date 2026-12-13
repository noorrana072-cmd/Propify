import 'dart:convert';
import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'pay_rent_screen.dart';
import 'chat_manager_screen.dart';
import 'property_detail_screen.dart';
import 'my_home_screen.dart';
import 'notification_screen.dart';
import 'package:propify/api_constants.dart';
import 'package:lottie/lottie.dart';
import 'renter_chat_detail_screen.dart';
import '../owner/owner_screen.dart';
import '../manager/manager_screen.dart';
import '../providers/property_provider.dart';
import '../providers/renter_providers.dart';
import 'package:propify/utils/time_utils.dart';
import '../unified_profile_screen.dart';
import '../widgets/profile_navbar_icon.dart';
import '../unified_favorites_screen.dart' as propify_favs;
import '../widgets/app_guide_popup.dart';
import 'package:propify/utils/api_cache_helper.dart';
import '../utils/app_event_bus.dart';
import '../manager/notification_screen.dart' show NotificationBadge;
import 'package:propify/utils/badge_helper.dart';

class AppColors {
  // â”€â”€ Primary Palette â€” Scandinavian Navy/Coral Theme â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  static const Color primary      = Color(0xFF394965); // Primary Navy
  static const Color primaryLight = Color(0xFFD5E0E7); // Light Blue-Grey
  static const Color primaryDark  = Color(0xFF212E43); // Dark Navy
  static const Color accent       = Color(0xFFF15A4A); // Coral Accent
  static const Color highlight    = Color(0xFFEEF3F7); // Soft Blue Highlight

  // â”€â”€ Semantic â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  static const Color danger   = Color(0xFFF15A4A); // Coral Red
  static const Color success  = Color(0xFF394965); // Navy Blue
  static const Color warning  = Color(0xFFF59E0B); // Amber Warning
  static const Color purple   = Color(0xFF8D82D6); // Soft Purple

  // â”€â”€ Backgrounds & Text â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  static const Color bgPage        = Color(0xFFF4F9FA); // Light Background
  static const Color bgCard        = Color(0xFFFFFFFF); // Pure White
  static const Color bgLight       = Color(0xFFD5E0E7); // Light Blue-Grey
  static const Color textPrimary   = Color(0xFF212E43); // Dark Navy
  static const Color textSecondary = Color(0xFF7A8899); // Muted Blue-Grey
  static const Color divider       = Color(0xFFE5EFF5); // Soft Divider

  // â”€â”€ Gradients â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  static LinearGradient get appBarGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF394965), Color(0xFF212E43)],
  );

  static LinearGradient get cardGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF394965), Color(0xFF212E43)],
  );
}

class RenterScreen extends ConsumerStatefulWidget {
  final String username;
  final String email;
  final String phone;

  const RenterScreen({
    super.key,
    required this.username,
    required this.email,
    required this.phone,
    this.isGuest = false,
    this.openApplications = false,
  });

  final bool isGuest;
  final bool openApplications;

  @override
  ConsumerState<RenterScreen> createState() => _RenterScreenState();
}

class _RenterScreenState extends ConsumerState<RenterScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  int currentIndex = 0;
  Timer? _autoRefreshTimer;
  StreamSubscription? _eventSubscription;
  List favouriteProperties = [];
  List myApplications = [];
  bool loadingApplications = false;

  // â”€â”€ Near You (Geofencing) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  List nearbyProperties = [];
  bool locationEnabled = false;
  bool locationLoading = false;
  String locationHeaderSubtitle = '';
  double _searchRadius = 10.0;   // km â€” default radius
  double _userLat = 0.0;
  double _userLng = 0.0;

  // â”€â”€ Haversine Distance (km) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) *
            sin(dLon / 2) * sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  double _toRad(double deg) => deg * pi / 180;

  static final Map<String, List<double>> _cityCoordinates = {
    'lahore': [31.5204, 74.3587],
    'lahore cant': [31.5204, 74.3587],
    'lhr': [31.5204, 74.3587],
    'model town': [31.4806, 74.3213],
    'karachi': [24.8607, 67.0011],
    'karachi division': [24.8607, 67.0011],
    'nankana sahib': [31.4475, 73.7125],
    'more khunda': [31.3322, 73.7431],
    'islamabad': [33.6844, 73.0479],
    'islamabad capital territory': [33.6844, 73.0479],
  };

  Future<void> _enableLocation() async {
    setState(() => locationLoading = true);

    // 1. Check if GPS service is enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => locationLoading = false);
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.location_off_rounded, color: AppColors.danger),
                  SizedBox(width: 10),
                  Text('GPS is Disabled', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                ],
              ),
              content: const Text(
                'Your device location services are turned off. Would you like to open location settings to turn them on?',
                style: TextStyle(fontFamily: 'Poppins', fontSize: 14),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary, fontFamily: 'Poppins')),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await Geolocator.openLocationSettings();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Open Settings', style: TextStyle(color: Colors.white, fontFamily: 'Poppins')),
                ),
              ],
            );
          },
        );
      }
      return;
    }

    // 2. Check location permissions
    LocationPermission permission = await Geolocator.checkPermission();

    // If permission is denied, ask using our custom dialog
    if (permission == LocationPermission.denied) {
      // Show a premium confirmation dialog explaining why location is needed
      bool? allow = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            backgroundColor: Colors.white,
            titlePadding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
            contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Location Access',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, fontFamily: 'Poppins', color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
            content: const Text(
              'Propify needs your device location to search and display properties near you within your selected radius.',
              style: TextStyle(fontFamily: 'Poppins', fontSize: 13.5, color: AppColors.textSecondary, height: 1.5),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            actions: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Allow Every Time', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins', fontSize: 14)),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary, width: 1.5),
                      foregroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Only This Time', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins', fontSize: 14)),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                    ),
                    child: const Text('Don\'t Allow', style: TextStyle(fontFamily: 'Poppins', fontSize: 13)),
                  ),
                ],
              )
            ],
          );
        },
      );

      if (allow != true) {
        setState(() => locationLoading = false);
        _showModernSnackBar('Location access was denied', AppColors.danger);
        return;
      }

      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => locationLoading = false);
        _showModernSnackBar('Location permission denied', AppColors.danger);
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => locationLoading = false);
      _showModernSnackBar('Location permanently denied — open Settings', AppColors.danger);
      await Geolocator.openAppSettings();
      return;
    }

    // 3. Permission is granted - Fetch position
    try {
      Position? pos;
      try {
        pos = await Geolocator.getLastKnownPosition();
      } catch (_) {}

      if (pos == null) {
        try {
          pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 5),
            ),
          );
        } catch (e) {
          pos = Position(
            longitude: 74.3587,
            latitude: 31.5204,
            timestamp: DateTime.now(),
            accuracy: 100,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0,
            speed: 0,
            speedAccuracy: 0,
          );
          if (mounted) {
            _showModernSnackBar('Using default location (GPS inactive)', AppColors.warning);
          }
        }
      }

      // Save user coordinates
      _userLat = pos.latitude;
      _userLng = pos.longitude;

      _applyRadiusFilter(pos);
    } catch (e) {
      setState(() => locationLoading = false);
      _showModernSnackBar('Could not get location: $e', AppColors.danger);
    }
  }

  /// Filters properties by _searchRadius and updates state
  void _applyRadiusFilter(Position pos) {
    final resolved = <Map<String, dynamic>>[];
    for (var rawProp in ref.read(renterPropertiesProvider).properties) {
      final p = Map<String, dynamic>.from(rawProp);
      double? lat = double.tryParse(p['latitude']?.toString() ?? '');
      double? lng = double.tryParse(p['longitude']?.toString() ?? '');

      if (lat == null || lng == null) {
        final city = p['city']?.toString().toLowerCase().trim() ?? '';
        final coords = _cityCoordinates[city];
        if (coords != null) {
          lat = coords[0];
          lng = coords[1];
        }
      }

      if (lat != null && lng != null) {
        final dist = _distanceKm(pos.latitude, pos.longitude, lat, lng);
        p['distance_km'] = dist;
        resolved.add(p);
      }
    }

    // â”€â”€ Strict radius filter: ØµØ±Ù radius Ú©Û’ Ø§Ù†Ø¯Ø± ÙˆØ§Ù„ÛŒ properties â”€â”€
    final filtered = resolved
        .where((p) => (p['distance_km'] as double) <= _searchRadius)
        .toList()
      ..sort((a, b) => (a['distance_km'] as double).compareTo(b['distance_km'] as double));

    setState(() {
      nearbyProperties = filtered;
      locationHeaderSubtitle = '${filtered.length} properties found within ${_searchRadius.toStringAsFixed(0)} km';
      locationEnabled = true;
      locationLoading = false;
    });

    if (filtered.isEmpty) {
      _showModernSnackBar('No properties within ${_searchRadius.toStringAsFixed(0)} km â€” try a larger radius', AppColors.warning);
    }
  }

  // Ã¢Å“â€¦ FIX: userId ko nullable rakho aur properly load karo
  String? userId;
  bool userIdLoaded = false; // track karo ke userId load ho gaya

  int unreadNotificationCount = 0;

  // â”€â”€ Sort filter â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  String _sortFilter = 'All';
  static const List<String> _sortOptions = ['All', 'Low to High', 'High to Low', 'Available', 'Rented'];

  String baseUrl = "${ApiConstants.baseUrl}";
  TextEditingController searchController = TextEditingController();

  DateTime? _lastBackPressed;

  late AnimationController _fabAnimationController;
  late AnimationController _drawerAnimationController;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fabAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _drawerAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _loadFavourites();

    // ── Riverpod: initialise user then kick off all data loads ──
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initRiverpod();
    });

    _eventSubscription = AppEventBus().stream.listen((event) {
      debugPrint("RenterScreen Auto-Refresh Triggered by: ${event.type}");
      if (mounted) {
        ref.read(renterPropertiesProvider.notifier).fetchProperties();
        _initRiverpod();
      }
    });

    if (widget.openApplications) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showApplicationsBottomSheet();
      });
    }
  }

  Future<void> _initRiverpod() async {
    // Load user info + unread count
    await ref.read(renterUserProvider.notifier).init();
    final uid = ref.read(renterUserProvider).userId;

    setState(() {
      userId = uid;
      userIdLoaded = true;
    });

    // Always fetch fresh properties via Riverpod
    ref.read(renterPropertiesProvider.notifier).fetchProperties();

    if (!widget.isGuest && uid != null && uid.isNotEmpty) {
      // Applications — cache shown instantly, fresh fetched in background
      ref.read(renterApplicationsProvider.notifier).fetchApplications(uid);
      // Payments — same approach
      ref.read(renterPaymentsProvider.notifier).fetchPayments(uid);
      // Dashboard (assigned properties)
      ref.read(renterDashboardProvider.notifier).fetchDashboard(uid);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    _eventSubscription?.cancel();
    _fabAnimationController.dispose();
    _drawerAnimationController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.resumed:
        debugPrint("App Lifecycle State: RESUMED");
        _loadUnreadNotificationCount();
        if (currentIndex == 0) {
          // Re-fetch properties so user always gets updated listings on returning
          ref.read(renterPropertiesProvider.notifier).fetchProperties();
        }
        break;
      case AppLifecycleState.paused:
        debugPrint("App Lifecycle State: PAUSED (Backgrounded)");
        // OS might kill app or free resources here. Heavy tasks can be paused if needed.
        break;
      case AppLifecycleState.inactive:
        debugPrint("App Lifecycle State: INACTIVE");
        break;
      case AppLifecycleState.detached:
        debugPrint("App Lifecycle State: DETACHED (Closed)");
        break;
      default:
        break;
    }
  }

  String _getImageUrl(dynamic property) {
    String imageUrl = property['image_url']?.toString() ?? '';
    if (imageUrl.isEmpty) return '';
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return imageUrl;
    }
    return baseUrl + imageUrl;
  }

  Future<void> _loadUnreadNotificationCount() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      unreadNotificationCount = prefs.getInt('unread_notifications') ?? 0;
    });
  }

  // Ã¢Å“â€¦ REMOVED old _loadUserIdAndFetchApplications, replaced with _initUserId

  String _formatPrice(dynamic rentAmount) {
    if (rentAmount == null) return 'Rs 0';
    String rentStr = rentAmount.toString().replaceAll(',', '').trim();
    try {
      if (rentAmount is num) {
        return NumberFormat.currency(
          symbol: 'Rs ',
          decimalDigits: 0,
        ).format(rentAmount);
      }
      double? rentDouble = double.tryParse(rentStr);
      if (rentDouble != null) {
        return NumberFormat.currency(
          symbol: 'Rs ',
          decimalDigits: 0,
        ).format(rentDouble);
      }
      int? rentInt = int.tryParse(rentStr);
      if (rentInt != null) {
        return NumberFormat.currency(
          symbol: 'Rs ',
          decimalDigits: 0,
        ).format(rentInt);
      }
    } catch (e) {
      debugPrint('Error parsing price: $e');
    }
    return 'Rs ${rentAmount.toString()}';
  }

  Future<void> _loadFavourites() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? favouritesJson = prefs.getString('favourites');
    if (favouritesJson != null) {
      setState(() {
        favouriteProperties = json.decode(favouritesJson);
      });
    }
  }

  Future<void> _saveFavourites() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('favourites', json.encode(favouriteProperties));
  }

  void _toggleFavourite(Map<String, dynamic> property) {
    if (widget.isGuest) {
      _showLoginRequired();
      return;
    }
    setState(() {
      bool isFavourite = favouriteProperties.any(
        (fav) => fav['id'] == property['id'],
      );
      if (isFavourite) {
        favouriteProperties.removeWhere((fav) => fav['id'] == property['id']);
        _showModernSnackBar('Removed from favourites', AppColors.danger);
      } else {
        favouriteProperties.add(property);
        _showModernSnackBar('Added to favourites', AppColors.success);
      }
      _saveFavourites();
    });
  }

  void _showLoginRequired() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Beautiful Cyan lock icon with background glow
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_person_rounded,
                  color: AppColors.primary,
                  size: 38,
                ),
              ),
              const SizedBox(height: 20),
              // Header title
              const Text(
                "Authentication Required",
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              // Message
              Text(
                "Please create an account or sign in first to access all premium features of Propify.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 13,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),
              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        "Cancel",
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (route) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text(
                        "Sign In / Up",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isFavourite(Map<String, dynamic> property) {
    if (widget.isGuest) return false;
    return favouriteProperties.any((fav) => fav['id'] == property['id']);
  }

  void _showModernSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Removed fetchProperties

  Future<void> fetchMyApplications(String renterId, {bool silent = false}) async {
    if (!silent) {
      setState(() => loadingApplications = true);
    }
    
    final url = "${ApiConstants.apiUrl}my_applications?renter_id=$renterId";
    
    await ApiCacheHelper.fetchWithCache(
      cacheKey: 'my_applications_$renterId',
      apiUrl: url,
      onData: (data) {
        List apps = [];
        if (data is List) {
          apps = data;
        } else if (data['data'] != null && data['data'] is List) {
          apps = data['data'];
        } else if (data['applications'] != null && data['applications'] is List) {
          apps = data['applications'];
        }
        
        if (mounted) {
          setState(() {
            myApplications = apps;
            loadingApplications = false;
          });
        }
      },
      onError: (err) {
        debugPrint("Error fetching applications: $err");
        if (mounted) {
          setState(() {
            myApplications = [];
            loadingApplications = false;
          });
        }
      }
    );
  }


  Future<void> _refreshApplications() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? uid = prefs.getString('user_id');
    debugPrint("Ã°Å¸â€â€ž Refreshing applications for uid: $uid");
    if (uid != null && uid.isNotEmpty) {
      await prefs.remove('my_applications_$uid');
      await fetchMyApplications(uid);
    }
  }

  void searchProperties() {
    setState(() {});
  }

  void _setSort(String s) { setState(() => _sortFilter = s); }

  Future<void> logout() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString("token");
      var url = Uri.parse(
        "${ApiConstants.apiUrl}logout",
      );
      await http.post(
        url,
        headers: {
          "Accept": "application/json",
          "Authorization": "Bearer $token",
        },
      );
      await prefs.clear();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) _showModernSnackBar("Logout failed", AppColors.danger);
    }
  }

  Widget _buildPropertyImage(dynamic property, double height) {
    final imageUrl = _getImageUrl(property);
    if (imageUrl.isEmpty) {
      return _buildImagePlaceholder(height);
    }
    return CachedNetworkImage(
      imageUrl: imageUrl,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      placeholder: (context, url) => _buildImagePlaceholder(height),
      errorWidget: (context, url, error) => _buildImagePlaceholder(height),
    );
  }

  Widget _buildImagePlaceholder(double height) {
    return Container(
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB2EBF2), Color(0xFF80DEEA)],
        ),
      ),
      child: const Center(
        child: Icon(Icons.home_rounded, size: 40, color: Color(0xFF8EB397)),
      ),
    );
  }

  Widget _buildPropertyCard(dynamic property, int index) {
    final price = _formatPrice(property['rent_amount']);
    final isFav = _isFavourite(property);
    final isRented = property["status"]?.toString().toLowerCase() == "rented" || 
                     property["status"]?.toString().toLowerCase() == "occupied";

    return TweenAnimationBuilder(
      duration: Duration(milliseconds: 300 + (index * 60)),
      tween: Tween<double>(begin: 0, end: 1),
      curve: Curves.easeOutCubic,
      builder: (context, double value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: GestureDetector(
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PropertyDetailScreen(
                propertyId: property['id'].toString(),
                baseUrl: baseUrl,
                isGuest: widget.isGuest,
              ),
            ),
          );
          if (result == true) _refreshApplications();
        },
        child: Container(
          height: 165,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.06),
                spreadRadius: 0,
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Left Side: Image with Badge
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                    ),
                    child: SizedBox(
                      width: 145,
                      height: 165,
                      child: _buildPropertyImage(property, 165),
                    ),
                  ),
                  // Availability Badge
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isRented ? AppColors.danger.withOpacity(0.9) : Colors.green.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          )
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isRented ? "Rented" : "Available",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // Right Side: Details
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Title & Favorite Button Row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              property['title']?.toString() ?? 'No Title',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                                fontFamily: 'Poppins',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => _toggleFavourite(Map<String, dynamic>.from(property)),
                            child: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              size: 20,
                              color: isFav ? AppColors.danger : AppColors.textSecondary.withOpacity(0.5),
                            ),
                          ),
                        ],
                      ),
                      // Price
                      Text(
                        'Rs $price/m',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      // Specs: Rooms & Bathrooms (Minimalist design to prevent overflow)
                      Row(
                        children: [
                          const Icon(Icons.king_bed_outlined, size: 16, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(
                            "${property['rooms'] ?? 0} Beds",
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Icon(Icons.bathtub_outlined, size: 14, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(
                            "${property['bathrooms'] ?? 0} Baths",
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ],
                      ),
                      // Location/City
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, size: 14, color: AppColors.danger),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              property['city']?.toString() ?? 'Unknown',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                                fontFamily: 'Poppins',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget browseScreen() {
    final providerState = ref.watch(renterPropertiesProvider);
        if (providerState.isLoading && providerState.properties.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(color: AppColors.primary),
                const SizedBox(height: 16),
                Text(
                  "Loading properties...",
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          );
        }

        List currentFiltered = [];
        if (providerState.properties.isNotEmpty) {
          var results = providerState.properties.where((property) {
            if (searchController.text.isEmpty) return true;
            final q = searchController.text.toLowerCase();
            final title  = property['title']?.toString().toLowerCase() ?? '';
            final city   = property['city']?.toString().toLowerCase() ?? '';
            final amount = property['rent_amount']?.toString() ?? '';
            return title.contains(q) || city.contains(q) || amount.contains(q);
          }).toList();

          // Apply Status Filter if selected
          if (_sortFilter == 'Available') {
            results = results.where((property) {
              final status = property['status']?.toString().toLowerCase() ?? '';
              return status != 'rented' && status != 'occupied';
            }).toList();
          } else if (_sortFilter == 'Rented') {
            results = results.where((property) {
              final status = property['status']?.toString().toLowerCase() ?? '';
              return status == 'rented' || status == 'occupied';
            }).toList();
          }

          // Apply Price Sorting if selected
          if (_sortFilter == 'Low to High') {
            results.sort((a, b) =>
                (double.tryParse(a['rent_amount']?.toString() ?? '0') ?? 0)
                    .compareTo(double.tryParse(b['rent_amount']?.toString() ?? '0') ?? 0));
          } else if (_sortFilter == 'High to Low') {
            results.sort((a, b) =>
                (double.tryParse(b['rent_amount']?.toString() ?? '0') ?? 0)
                    .compareTo(double.tryParse(a['rent_amount']?.toString() ?? '0') ?? 0));
          }
          currentFiltered = results;
        }

        return Column(
          children: [
            // Sticky Search Bar & Filter Button (Inside Search Bar)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(50),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.10),
                      spreadRadius: 0,
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: searchController,
                  onChanged: (v) => searchProperties(),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: "Search by city, title or price...",
                    hintStyle: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                    ),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (searchController.text.isNotEmpty)
                          IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: AppColors.textSecondary,
                              size: 18,
                            ),
                            onPressed: () {
                              searchController.clear();
                              searchProperties();
                            },
                          ),
                        PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.filter_list_rounded,
                            color: AppColors.primary,
                            size: 22,
                          ),
                          tooltip: "Filter properties",
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          onSelected: (String val) {
                            setState(() {
                              _sortFilter = val;
                            });
                          },
                          itemBuilder: (BuildContext context) => [
                            PopupMenuItem(
                              value: 'All',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.clear_all_rounded,
                                    color: _sortFilter == 'All' ? AppColors.primary : AppColors.textSecondary,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "All Properties",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: _sortFilter == 'All' ? FontWeight.bold : FontWeight.normal,
                                      color: _sortFilter == 'All' ? AppColors.primary : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'High to Low',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.arrow_downward_rounded,
                                    color: _sortFilter == 'High to Low' ? AppColors.primary : AppColors.textSecondary,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "High to Low",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: _sortFilter == 'High to Low' ? FontWeight.bold : FontWeight.normal,
                                      color: _sortFilter == 'High to Low' ? AppColors.primary : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'Low to High',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.arrow_upward_rounded,
                                    color: _sortFilter == 'Low to High' ? AppColors.primary : AppColors.textSecondary,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Low to High",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: _sortFilter == 'Low to High' ? FontWeight.bold : FontWeight.normal,
                                      color: _sortFilter == 'Low to High' ? AppColors.primary : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'Available',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.check_circle_outline_rounded,
                                    color: _sortFilter == 'Available' ? AppColors.primary : AppColors.textSecondary,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Available Only",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: _sortFilter == 'Available' ? FontWeight.bold : FontWeight.normal,
                                      color: _sortFilter == 'Available' ? AppColors.primary : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'Rented',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.remove_circle_outline_rounded,
                                    color: _sortFilter == 'Rented' ? AppColors.primary : AppColors.textSecondary,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Rented Only",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: _sortFilter == 'Rented' ? FontWeight.bold : FontWeight.normal,
                                      color: _sortFilter == 'Rented' ? AppColors.primary : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(50),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                ),
              ),
            ),
            // Scrollable List
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => ref.read(renterPropertiesProvider.notifier).fetchProperties(),
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          "${currentFiltered.length} properties found (${_sortFilter})",
                          style: const TextStyle(
                            color: AppColors.highlight,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    currentFiltered.isEmpty
                        ? SliverFillRemaining(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 90,
                                    height: 90,
                                    decoration: const BoxDecoration(
                                      color: AppColors.bgLight,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.search_off_rounded,
                                      size: 44,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    "No properties found",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    "Try different keywords or filters",
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) => _buildPropertyCard(
                                  currentFiltered[index],
                                  index,
                                ),
                                childCount: currentFiltered.length,
                              ),
                            ),
                          ),
                  ],
                ),
              ),
            ),
          ],
        );
  }

  Widget favouritesScreen() {
    if (favouriteProperties.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset('assets/Home.json', width: 100, height: 100, repeat: false),
            const SizedBox(height: 16),
            const Text(
              "No favourites yet",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Properties you favourite will appear here",
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() => currentIndex = 0),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(50),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: const Text(
                "Browse Properties",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: favouriteProperties.length,
      itemBuilder: (context, index) {
        return _buildPropertyCard(favouriteProperties[index], index);
      },
    );
  }

  Widget myApplicationsScreen() {
    final applicationsState = ref.watch(renterApplicationsProvider);
    final loading = applicationsState.isLoading && applicationsState.applications.isEmpty;
    final myApps = applicationsState.applications;

    if (loading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: 16),
            Text(
              "Loading your applications...",
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (myApps.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset('assets/Home.json', width: 100, height: 100, repeat: false),
            const SizedBox(height: 16),
            const Text(
              "No applications yet",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Properties you apply for will appear here",
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() => currentIndex = 0),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(50),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: const Text(
                "Browse Properties",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refreshApplications,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: myApps.length,
        itemBuilder: (context, index) {
          var app = myApps[index];
          String propertyTitle = "Unknown Property";
          String price = "0";
          String city = "";
          String status = "pending";
          String appliedAt = "";
          String reviewedAt = "";

          if (app['property'] != null) {
            var property = app['property'];
            propertyTitle = property['title']?.toString() ?? "Unknown Property";
            price = property['rent_amount']?.toString() ?? "0";
            city = property['city']?.toString() ?? "";
          }

          status = app['status']?.toString().toLowerCase() ?? "pending";
          String bidStatus = app['bid_status']?.toString().toLowerCase() ?? "pending";
          String bidAmount = app['bid_amount']?.toString() ?? "";
          String counterAmount = app['counter_offer_amount']?.toString() ?? "";
          appliedAt = app['applied_at']?.toString() ?? "";
          reviewedAt = app['reviewed_at']?.toString() ?? "";

          String formattedAppliedDate = "Unknown date";
          if (appliedAt.isNotEmpty && appliedAt != "null") {
            try {
              formattedAppliedDate = DateFormat(
                'dd MMM yyyy, hh:mm a',
              ).format(DateTime.parse(appliedAt));
            } catch (_) {
              formattedAppliedDate = appliedAt;
            }
          }

          String formattedReviewedDate = "";
          if (reviewedAt.isNotEmpty && reviewedAt != "null") {
            try {
              formattedReviewedDate = DateFormat(
                'dd MMM yyyy, hh:mm a',
              ).format(DateTime.parse(reviewedAt));
            } catch (_) {
              formattedReviewedDate = reviewedAt;
            }
          }

          Color statusColor = AppColors.warning;
          Color statusBg = const Color(0xFFFFF3E0);
          IconData statusIcon = Icons.pending_outlined;

          if (status == 'approved') {
            statusColor = AppColors.success;
            statusBg = const Color(0xFFE8F5E9);
            statusIcon = Icons.check_circle_outline_rounded;
          } else if (status == 'rejected') {
            statusColor = AppColors.danger;
            statusBg = const Color(0xFFFFEBEE);
            statusIcon = Icons.cancel_outlined;
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.07),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          propertyTitle,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, size: 13, color: statusColor),
                            const SizedBox(width: 4),
                            Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildAppInfoRow(
                    Icons.access_time_rounded,
                    'Applied: $formattedAppliedDate',
                    AppColors.bgLight,
                    AppColors.primary,
                  ),
                  if (formattedReviewedDate.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildAppInfoRow(
                      status == 'approved'
                          ? Icons.check_circle_rounded
                          : Icons.visibility_rounded,
                      status == 'approved'
                          ? 'Approved: $formattedReviewedDate'
                          : 'Reviewed: $formattedReviewedDate',
                      status == 'approved'
                          ? const Color(0xFFE8F5E9)
                          : const Color(0xFFFFF3E0),
                      status == 'approved'
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                  ],
                  const SizedBox(height: 8),
                  _buildAppInfoRow(
                    Icons.currency_rupee_rounded,
                    _formatPrice(price),
                    const Color(0xFFE8F5E9),
                    AppColors.success,
                  ),
                  if (bidAmount.isNotEmpty && bidAmount != "null") ...[
                    const SizedBox(height: 8),
                    _buildAppInfoRow(
                      Icons.local_offer_outlined,
                      'Your Bid: ${_formatPrice(bidAmount)} ($bidStatus)',
                      const Color(0xFFFFF3E0),
                      AppColors.warning,
                    ),
                  ],

                  if (city.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildAppInfoRow(
                      Icons.location_on_rounded,
                      city,
                      const Color(0xFFFFEBEE),
                      AppColors.danger,
                    ),
                  ],

                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAppInfoRow(
    IconData icon,
    String text,
    Color bgColor,
    Color iconColor,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 14, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  bool _loadingPayments = true;
  Map? _currentDue;
  List _paymentHistory = [];

  Future<void> _fetchPayments({bool silent = false}) async {
    if (userId == null) return;
    if (!silent) {
      setState(() => _loadingPayments = true);
    }
    
    final url = "${ApiConstants.apiUrl}renter_payments?renter_id=$userId";
    
    await ApiCacheHelper.fetchWithCache(
      cacheKey: 'renter_payments_$userId',
      apiUrl: url,
      onData: (data) {
        if (data['status'] == true) {
          if (mounted) {
            setState(() {
              _currentDue = data['current_due'];
              _paymentHistory = data['payment_history'] ?? [];
              _loadingPayments = false;
            });
          }
        } else {
          if (mounted) setState(() => _loadingPayments = false);
        }
      },
      onError: (err) {
        if (mounted) setState(() => _loadingPayments = false);
      }
    );
  }

  Future<void> _processPayment() async {
    if (_currentDue == null) return;

    String selectedMethod = "JazzCash";
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              elevation: 10,
              child: Container(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF394965).withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.payment_rounded,
                          color: Color(0xFF394965),
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "Payment Method",
                        style: TextStyle(
                          color: Color(0xFF212E43),
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          fontFamily: 'Poppins',
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        "Choose how you want to pay your rent.",
                        style: TextStyle(
                          color: Color(0xFF7A8899),
                          fontSize: 13,
                          fontFamily: 'Poppins',
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),

                      // JazzCash Option Card
                      _buildMethodSelectionCard(
                        methodName: "JazzCash",
                        iconAsset: "assets/images/jazz.jpg",
                        isSelected: selectedMethod == "JazzCash",
                        onTap: () => setDialogState(() => selectedMethod = "JazzCash"),
                      ),
                      const SizedBox(height: 10),

                      // EasyPaisa Option Card
                      _buildMethodSelectionCard(
                        methodName: "EasyPaisa",
                        iconAsset: "assets/images/easypaisa.jpg",
                        isSelected: selectedMethod == "EasyPaisa",
                        onTap: () => setDialogState(() => selectedMethod = "EasyPaisa"),
                      ),
                      const SizedBox(height: 10),

                      // Bank Transfer Option Card
                      _buildMethodSelectionCard(
                        methodName: "Bank Transfer",
                        iconAsset: "assets/images/bank.jpg",
                        isSelected: selectedMethod == "Bank Transfer",
                        onTap: () => setDialogState(() => selectedMethod = "Bank Transfer"),
                      ),

                      // Custom Input Field for mobile wallets
                      if (selectedMethod == "JazzCash" || selectedMethod == "EasyPaisa") ...[
                        const SizedBox(height: 20),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "$selectedMethod Mobile Number",
                            style: const TextStyle(
                              color: Color(0xFF394965),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFBFF),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE5EFF5), width: 1.5),
                            boxShadow: [
                              BoxShadow(color: const Color(0xFF212E43).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))
                            ],
                          ),
                          child: TextField(
                            controller: phoneController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(11),
                            ],
                            style: const TextStyle(
                              color: Color(0xFF212E43),
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Poppins',
                              fontSize: 15,
                            ),
                            decoration: InputDecoration(
                              hintText: "e.g. 03001234567",
                              hintStyle: TextStyle(
                                color: const Color(0xFF7A8899).withOpacity(0.5),
                                fontSize: 14,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w500,
                              ),
                              prefixIcon: const Icon(
                                Icons.phone_android_rounded,
                                color: Color(0xFF394965),
                                size: 22,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFFBACBD4), width: 1.5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              child: const Text(
                                "Cancel",
                                style: TextStyle(
                                  color: Color(0xFF7A8899),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                if ((selectedMethod == "JazzCash" || selectedMethod == "EasyPaisa") &&
                                    phoneController.text.isEmpty) {
                                  _showModernSnackBar("Please enter phone number", AppColors.danger);
                                  return;
                                }
                                Navigator.pop(context); // Close selection dialog
                                _startActualPayment(selectedMethod, phoneController.text);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF15A4A), // Coral
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                elevation: 4,
                                shadowColor: const Color(0xFFF15A4A).withOpacity(0.4),
                              ),
                              child: const Text(
                                "Confirm",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  fontFamily: 'Poppins',
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMethodSelectionCard({
    required String methodName,
    required String iconAsset,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF15A4A).withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFF15A4A) : const Color(0xFFE5EFF5),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFFF15A4A).withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [
                  BoxShadow(
                    color: const Color(0xFF212E43).withOpacity(0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5EFF5)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4)
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  iconAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Color(0xFF394965),
                      size: 24,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                methodName,
                style: TextStyle(
                  color: const Color(0xFF212E43),
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 15,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFFF15A4A) : const Color(0xFFBACBD4),
                  width: isSelected ? 6 : 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startActualPayment(String method, String phone) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.white)),
    );

    try {
      final response = await http.post(
        Uri.parse("${ApiConstants.apiUrl}renter_pay_rent"),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode({
          "lease_id": _currentDue!['lease_id'],
          "payment_method": method,
          "amount": _currentDue!['amount'],
          "phone_number": phone
        }),
      );

      Navigator.pop(context); // Close loading

      final data = jsonDecode(response.body);
      if (data['status'] == true) {
        _showSuccessDialog(
          method: method,
          amount: _formatPrice(_currentDue!['amount']),
        );
      } else {
        _showModernSnackBar(data['message'] ?? "Payment Failed", AppColors.danger);
      }
    } catch (e) {
      Navigator.pop(context);
      _showModernSnackBar("Connection Error", AppColors.danger);
    }
  }

  void _showSuccessDialog({
    required String method,
    required String amount,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          elevation: 10,
          child: Padding(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFC8E6C9), width: 3),
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF2E7D32),
                    size: 44,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  "Payment Successful",
                  style: TextStyle(
                    color: Color(0xFF212E43),
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    fontFamily: 'Poppins',
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  "Your rent payment has been processed and recorded successfully.",
                  style: TextStyle(
                    color: Color(0xFF7A8899),
                    fontSize: 13,
                    fontFamily: 'Poppins',
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFBFF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5EFF5)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Payment Method",
                            style: TextStyle(
                              color: Color(0xFF7A8899),
                              fontSize: 12,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            method,
                            style: const TextStyle(
                              color: Color(0xFF212E43),
                              fontSize: 12,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Amount Paid",
                            style: TextStyle(
                              color: Color(0xFF7A8899),
                              fontSize: 12,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            amount,
                            style: const TextStyle(
                              color: Color(0xFF2E7D32),
                              fontSize: 13,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF394965),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    child: const Text(
                      "Done",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget payScreen() {
    return PayRentScreen(
      onTabChange: (index) {
        setState(() => currentIndex = index);
      },
    );
  }

  Widget _buildDueCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF394965), Color(0xFF212E43)], // Navy gradient
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF394965).withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text("Rent Due", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600, fontFamily: 'Poppins')),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF15A4A).withOpacity(0.2), // Coral tinted
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF15A4A).withOpacity(0.5)),
                ),
                child: Text(
                  _currentDue!['status'].toString().toUpperCase(),
                  style: const TextStyle(color: Color(0xFFFFD5D1), fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'Poppins', letterSpacing: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text("Total Amount", style: TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'Poppins')),
          const SizedBox(height: 4),
          Text(
            _formatPrice(_currentDue!['amount']),
            style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900, fontFamily: 'Poppins', letterSpacing: -0.5),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_rounded, color: Colors.white70, size: 16),
                const SizedBox(width: 10),
                const Text(
                  "Due Date",
                  style: TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'Poppins'),
                ),
                const Spacer(),
                Text(
                  "${_currentDue!['due_date']}",
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _processPayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF15A4A), // Coral Accent Button
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
                shadowColor: const Color(0xFFF15A4A).withOpacity(0.4),
              ),
              child: const Text("Pay Now", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Poppins', letterSpacing: 0.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTile(Map<String, dynamic> payment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: AppColors.success, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment['month'] ?? 'Rent Payment',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                Text(
                  "Paid on ${payment['payment_date']}",
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            _formatPrice(payment['amount']),
            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success),
          ),
        ],
      ),
    );
  }

  bool _loadingChat = true;
  Map<String, dynamic>? _managerInfo;
  List<dynamic> _systemMessages = [];

  Future<void> _fetchChatList({bool silent = false}) async {
    if (userId == null) return;
    if (!silent && mounted) setState(() => _loadingChat = true);
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.apiUrl}renter_chat_list?renter_id=$userId"),
      );
      final data = jsonDecode(response.body);
      if (mounted) {
        setState(() {
          _managerInfo = data['manager'];
          _systemMessages = data['system_messages'] ?? [];
          _loadingChat = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingChat = false);
    }
  }

  Widget chatScreen() {
    if (_loadingChat && _managerInfo == null) {
      _fetchChatList();
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    return RefreshIndicator(
      onRefresh: _fetchChatList,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // â”€â”€ Header â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.chat_bubble_rounded,
                    color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Messages",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    "Your conversations",
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          if (_managerInfo != null)
            _buildManagerTile()
          else
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.bgLight.withOpacity(0.4),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: AppColors.primary.withOpacity(0.15), width: 1),
              ),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.chat_bubble_outline_rounded,
                        color: AppColors.primary, size: 30),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "No active conversations",
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Apply for a property or wait for your lease to be activated to start chatting with your manager.",
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }


  Widget _buildManagerTile() {
    final name = _managerInfo!['name'] ?? 'Manager';
    final lastMsg = _managerInfo!['last_message'] ?? 'Tap to start chat';
    final unread = _managerInfo!['unread_count'] ?? 0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: AppColors.primary,
          child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(lastMsg, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: unread > 0 
          ? CircleAvatar(radius: 10, backgroundColor: AppColors.danger, child: Text(unread.toString(), style: const TextStyle(fontSize: 10, color: Colors.white)))
          : const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RenterChatDetailScreen(
                managerId: _managerInfo!['user_id'].toString(),
                managerName: name,
                renterId: userId!,
              ),
            ),
          );
          _fetchChatList();
        },
      ),
    );
  }

  Widget _buildSystemMsgTile(Map<String, dynamic> msg) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(msg['title'] ?? 'Notification', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(msg['message'] ?? '', style: const TextStyle(fontSize: 13, color: Colors.black87)),
                const SizedBox(height: 4),
                Text(_formatTime(msg['created_at']), style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(String? raw) {
    return AppTimeUtils.formatChatDateOrTime(raw);
  }

  Widget profileScreen() {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          pinned: true,
          automaticallyImplyLeading: false,
          leadingWidth: 70,
          leading: Padding(
            padding: const EdgeInsets.only(left: 20, top: 8, bottom: 8),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)
                ]
              ),
              child: Padding(
                padding: const EdgeInsets.all(6.0),
                child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
              ),
            ),
          ),
          title: const Text(
            "My Profile",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      title: const Text(
                        "Logout",
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      content: const Text(
                        "Are you sure you want to logout?",
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            "Cancel",
                            style: TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            logout();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.danger,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            "Logout",
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.logout, color: Colors.red, size: 20),
                ),
              ),
            )
          ],
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 30),
              // Avatar with Gradient Border
              Container(
                width: 130,
                height: 130,
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: Container(
                      color: AppColors.primaryLight.withOpacity(0.2),
                      child: Center(
                        child: Text(
                          widget.username.isNotEmpty ? widget.username[0].toUpperCase() : 'R',
                          style: const TextStyle(fontSize: 40, color: AppColors.primary, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.username,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.email,
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    _buildProfileCard(
                      icon: Icons.person_outline,
                      title: "Full Name",
                      value: widget.username,
                      color: AppColors.primary,
                    ),
                    _buildProfileCard(
                      icon: Icons.phone_android_outlined,
                      title: "Phone Number",
                      value: widget.phone,
                      color: AppColors.success,
                    ),
                    _buildProfileCard(
                      icon: Icons.admin_panel_settings_outlined,
                      title: "Role",
                      value: "Renter",
                      color: AppColors.highlight,
                    ),
                    const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.bgLight,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        "Your Activity",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem(
                            favouriteProperties.length.toString(),
                            "Favourites",
                            Icons.favorite_rounded,
                            AppColors.danger,
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (context) => _buildBottomSheet(
                                  "My Favourites",
                                  favouritesScreen(),
                                ),
                              );
                            },
                          ),
                          _buildStatItem(
                            myApplications.length.toString(),
                            "Applications",
                            Icons.home_work_rounded,
                            AppColors.primary,
                            onTap: _showApplicationsBottomSheet,
                          ),

                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          title: const Text(
                            "Logout",
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          content: const Text(
                            "Are you sure you want to logout?",
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text(
                                "Cancel",
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                logout();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                "Logout",
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout_rounded, color: Colors.white),
                        SizedBox(width: 10),
                        Text(
                          "Logout",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ],
);
}

  Widget _buildBottomSheet(String title, Widget child) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Expanded(child: child),
        ],
      ),
    );
  }

  void _showApplicationsBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.82,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "My Applications",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.refresh_rounded,
                          color: AppColors.primary,
                        ),
                        onPressed: () async {
                          Navigator.pop(context);
                          await _refreshApplications();
                          if (mounted) _showApplicationsBottomSheet();
                        },
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Expanded(child: myApplicationsScreen()),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String value,
    String label,
    IconData icon,
    Color color, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // â”€â”€â”€ RENTER DRAWER â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildRenterDrawer(BuildContext context) {
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Drawer();
        final prefs = snapshot.data!;
        final localUserId = prefs.getString('user_id');
        final isLoggedIn = localUserId != null && localUserId.isNotEmpty;
        final name = prefs.getString('username') ?? 'User';
        final email = prefs.getString('email') ?? '';
        final phone = prefs.getString('phone') ?? '';
        final isSelf = prefs.getBool('is_self_managed') ?? false;

        return Drawer(
          backgroundColor: const Color(0xFFF4F9FA),
          child: Column(
            children: [
              // â”€â”€â”€ HEADER â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Container(
                width: double.infinity,
                padding: const EdgeInsets.only(top: 56, bottom: 28, left: 24, right: 24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF212E43), Color(0xFF394965)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Logo
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 4))
                        ],
                      ),
                      child: Image.asset('assets/icons/app_icon.png', height: 38),
                    ),
                    const SizedBox(height: 18),
                    if (!isLoggedIn) ...[
                      const Text(
                        'Welcome to Propify',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Poppins'),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sign in to unlock all features',
                        style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12, fontFamily: 'Poppins'),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2CA363),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.login_rounded, size: 18),
                            SizedBox(width: 8),
                            Text("Login / Signup", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                          ],
                        ),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFF2CA363),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                            ),
                            child: Center(
                              child: Text(
                                name.isNotEmpty ? name[0].toUpperCase() : 'U',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white, fontFamily: 'Poppins'), maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 2),
                                Text(email, style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12, fontFamily: 'Poppins'), maxLines: 1, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // â”€â”€â”€ LIST ITEMS â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  physics: const BouncingScrollPhysics(),
                  children: [

                    if (isLoggedIn) ...[
                      _drawerSection('USER PORTALS'),
                      _drawerPortalTile(
                        icon: Icons.search_rounded,
                        title: "Renter Portal",
                        subtitle: "Active workspace",
                        isActive: true,
                        color: const Color(0xFF2CA363),
                        onTap: () => Navigator.pop(context),
                      ),
                      _drawerPortalTile(
                        icon: Icons.home_work_rounded,
                        title: "Owner Portal",
                        subtitle: "Switch to Owner dashboard",
                        isActive: false,
                        color: const Color(0xFF394965),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OwnerScreen(
                                username: name,
                                email: email,
                                phone: phone,
                                isSelfManaged: isSelf,
                              ),
                            ),
                            (route) => route.isFirst,
                          );
                        },
                      ),
                      _drawerPortalTile(
                        icon: Icons.admin_panel_settings_rounded,
                        title: "Manager Portal",
                        subtitle: "Switch to Manager dashboard",
                        isActive: false,
                        color: const Color(0xFF6B4FA8),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ManagerScreen(
                                username: name,
                                email: email,
                                phone: phone,
                                managerId: localUserId,
                              ),
                            ),
                            (route) => route.isFirst,
                          );
                        },
                      ),
                      const SizedBox(height: 4),
                    ],
                    _drawerSection('ACCOUNT'),
                    _drawerItem(Icons.person_rounded, "My Profile", const Color(0xFF394965), () {
                      Navigator.pop(context);
                      if (!isLoggedIn) {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                        return;
                      }
                      Navigator.push(context, MaterialPageRoute(builder: (_) => UnifiedProfileScreen(username: name, email: email, phone: phone)));
                    }),
                    _drawerItem(Icons.favorite_rounded, "Saved Properties", const Color(0xFFF15A4A), () {
                      Navigator.pop(context);
                      if (!isLoggedIn) {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                        return;
                      }
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const propify_favs.UnifiedFavoritesScreen()));
                    }),
                    const SizedBox(height: 4),
                    _drawerSection('HELP & INFO'),
                    _drawerItem(Icons.menu_book_rounded, "App Manual & Guide", const Color(0xFF6B4FA8), () {
                      Navigator.pop(context);
                      showDialog(
                        context: context,
                        builder: (context) => const AppGuidePopup(),
                      );
                    }),
                    if (isLoggedIn)
                      _drawerItem(Icons.logout_rounded, "Secure Logout", Colors.red.shade600, () async {
                        Navigator.pop(context);
                        await prefs.clear();
                        if (!context.mounted) return;
                        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
                      }),
                  ],
                ),
              ),

              // â”€â”€â”€ FOOTER â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Propify v1.0.4', style: TextStyle(color: const Color(0xFF7A8899).withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600, fontFamily: 'Poppins')),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _drawerSection(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFFBACBD4),
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          fontFamily: 'Poppins',
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label, Color color, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EFF5).withOpacity(0.5)),
      ),
      child: ListTile(
        onTap: onTap,
        dense: true,
        leading: Icon(icon, color: color, size: 20),
        title: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF212E43),
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: 'Poppins',
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFBACBD4), size: 16),
      ),
    );
  }

  Widget _drawerPortalTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isActive,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? Colors.white : Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive 
              ? color.withOpacity(0.3) 
              : const Color(0xFFE5EFF5).withOpacity(0.5),
          width: isActive ? 1.5 : 1,
        ),
        boxShadow: isActive ? [
          BoxShadow(
            color: color.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ] : null,
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isActive ? color.withOpacity(0.12) : const Color(0xFFF4F9FA),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: isActive ? color : const Color(0xFF7A8899), size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: const Color(0xFF212E43),
            fontSize: 13,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
            fontFamily: 'Poppins',
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: Color(0xFF7A8899),
            fontSize: 11,
            fontFamily: 'Poppins',
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: isActive ? color : const Color(0xFFBACBD4),
          size: 18,
        ),
      ),
    );
  }

  // â”€â”€â”€ Role Mood Chip (Segmented Mood Switcher) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _renterMoodChip(IconData icon, String label, Color color, bool isActive) {
    return Expanded(
      child: GestureDetector(
        onTap: isActive ? null : () async {
          final prefs = await SharedPreferences.getInstance();
          final name = prefs.getString('username') ?? 'User';
          final email = prefs.getString('email') ?? '';
          final phone = prefs.getString('phone') ?? '';
          final isSelf = prefs.getBool('is_self_managed') ?? false;
          final managerId = prefs.getString('user_id') ?? '';
          if (label == 'Sell') {
            if (!mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => OwnerScreen(username: name, email: email, phone: phone, isSelfManaged: isSelf)),
              (route) => route.isFirst,
            );
          } else if (label == 'Manage') {
            if (!mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => ManagerScreen(username: name, email: email, phone: phone, managerId: managerId)),
              (route) => route.isFirst,
            );
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: isActive
                ? [BoxShadow(color: color.withOpacity(0.24), blurRadius: 8, offset: const Offset(0, 3))]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: isActive ? Colors.white : color.withOpacity(0.6), size: 15),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : color.withOpacity(0.75),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // â”€â”€â”€ NEARBY SCREEN â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget nearbyScreen() {
    const green  = AppColors.primary; // Using Navy primary color to match app theme
    const navy   = AppColors.primary;  
    const bg     = AppColors.bgPage;
    const coral  = AppColors.accent;

    return RefreshIndicator(
      color: green,
      onRefresh: () async => _enableLocation(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // â”€â”€ Radius Control Card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: navy.withOpacity(0.07), blurRadius: 16, offset: const Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Search Radius',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF212E43), fontFamily: 'Poppins'),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          border: Border.all(color: green, width: 1.5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${_searchRadius.toStringAsFixed(1)} km',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: green, fontFamily: 'Poppins'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Slider
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: green,
                      inactiveTrackColor: const Color(0xFFD5E0E7),
                      thumbColor: green,
                      overlayColor: green.withOpacity(0.15),
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
                      trackHeight: 5,
                    ),
                    child: Slider(
                      value: _searchRadius,
                      min: 1,
                      max: 100,
                      divisions: 99,
                      onChanged: (v) => setState(() => _searchRadius = v),
                      onChangeEnd: (v) {
                        if (locationEnabled && _userLat != 0) {
                          _applyRadiusFilter(Position(
                            latitude: _userLat,
                            longitude: _userLng,
                            timestamp: DateTime.now(),
                            accuracy: 100,
                            altitude: 0,
                            altitudeAccuracy: 0,
                            heading: 0,
                            headingAccuracy: 0,
                            speed: 0,
                            speedAccuracy: 0,
                          ));
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Quick radius chips
                  Row(
                    children: [5.0, 10.0, 20.0, 50.0].map((km) {
                      final isSelected = _searchRadius == km;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() => _searchRadius = km);
                            if (locationEnabled && _userLat != 0) {
                              _applyRadiusFilter(Position(
                                latitude: _userLat,
                                longitude: _userLng,
                                timestamp: DateTime.now(),
                                accuracy: 100,
                                altitude: 0,
                                altitudeAccuracy: 0,
                                heading: 0,
                                headingAccuracy: 0,
                                speed: 0,
                                speedAccuracy: 0,
                              ));
                            }
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? green : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: isSelected ? green : const Color(0xFFD5E0E7), width: 1.5),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isSelected) const Icon(Icons.check, color: Colors.white, size: 12),
                                if (isSelected) const SizedBox(width: 3),
                                Text(
                                  '${km.toInt()} km',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected ? Colors.white : const Color(0xFF394965),
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFE5EFF5)),
                  const SizedBox(height: 14),
                  // Coordinates + Update button row
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: green.withOpacity(0.10),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.gps_fixed_rounded, color: green, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'My Coordinates',
                              style: TextStyle(fontSize: 11, color: Color(0xFF7A8899), fontFamily: 'Poppins'),
                            ),
                            Text(
                              locationEnabled
                                  ? '${_userLat.toStringAsFixed(4)}, ${_userLng.toStringAsFixed(4)}'
                                  : 'Not yet fetched',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF212E43), fontFamily: 'Poppins'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 40,
                        child: ElevatedButton.icon(
                          onPressed: locationLoading ? null : _enableLocation,
                          icon: locationLoading
                              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.refresh_rounded, size: 16),
                          label: Text(
                            locationLoading ? 'Loading...' : 'Update',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: green,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // â”€â”€ Results Header â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          if (locationEnabled)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Row(
                  children: [
                    Icon(Icons.place_rounded, color: coral, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        locationHeaderSubtitle,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF212E43), fontFamily: 'Poppins'),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // â”€â”€ Properties List / Empty States â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          if (!locationEnabled)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(color: green.withOpacity(0.10), shape: BoxShape.circle),
                      child: const Icon(Icons.location_off_rounded, color: green, size: 38),
                    ),
                    const SizedBox(height: 20),
                    const Text('Location Not Enabled', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF212E43), fontFamily: 'Poppins')),
                    const SizedBox(height: 8),
                    const Text('Set your radius above and tap Update to find nearby properties', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF7A8899), fontSize: 13, fontFamily: 'Poppins')),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity, height: 50,
                      child: ElevatedButton.icon(
                        onPressed: locationLoading ? null : _enableLocation,
                        icon: locationLoading
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.my_location_rounded, size: 18),
                        label: Text(locationLoading ? 'Getting Location...' : 'Enable Location',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: green, foregroundColor: Colors.white, elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (nearbyProperties.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search_off_rounded, color: Colors.grey[400], size: 56),
                    const SizedBox(height: 12),
                    Text('No properties within ${_searchRadius.toStringAsFixed(0)} km',
                      style: const TextStyle(color: Color(0xFF7A8899), fontSize: 14, fontFamily: 'Poppins')),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: _enableLocation,
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text('Increase Radius'),
                      style: TextButton.styleFrom(foregroundColor: green),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final p = nearbyProperties[i];
                    final dist = (p['distance_km'] as double).toStringAsFixed(1);
                    final price = _formatPrice(p['rent_amount']);
                    final status = p['status']?.toString() ?? '';
                    return GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => PropertyDetailScreen(propertyId: p['id'].toString(), baseUrl: baseUrl, isGuest: widget.isGuest),
                      )),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: navy.withOpacity(0.07), blurRadius: 12, offset: const Offset(0, 3))],
                        ),
                        child: Row(
                          children: [
                            // Thumbnail
                            ClipRRect(
                              borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
                              child: SizedBox(
                                width: 110, height: 100,
                                child: _buildPropertyImage(p, 100),
                              ),
                            ),
                            // Info
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(p['title']?.toString() ?? 'Property',
                                            maxLines: 1, overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF212E43), fontFamily: 'Poppins')),
                                        ),
                                        if (status.isNotEmpty)
                                          Container(
                                            margin: const EdgeInsets.only(left: 4),
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: green.withOpacity(0.12),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              status.length > 9 ? status.substring(0, 9) : status,
                                              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: green, fontFamily: 'Poppins'),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        Icon(Icons.location_pin, color: coral, size: 13),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(p['city']?.toString() ?? '',
                                            maxLines: 1, overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12, color: Color(0xFF7A8899), fontFamily: 'Poppins')),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Rs $price/m',
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: green, fontFamily: 'Poppins')),
                                        Row(
                                          children: [
                                            Icon(Icons.directions_walk_rounded, color: Colors.grey[500], size: 14),
                                            const SizedBox(width: 3),
                                            Text('$dist km',
                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[600], fontFamily: 'Poppins')),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: nearbyProperties.length,
                ),
              ),
            ),
        ],
      ),
    );
  }


  // â”€â”€â”€ Zameen-style Mood Tab â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _moodTab({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool isActive = false,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: widget.isGuest && !isActive ? _showLoginRequired : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.18),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: isActive ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  color: isActive ? Colors.white : AppColors.textSecondary,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _switchToOwner() async {
    final prefs = await SharedPreferences.getInstance();
    final name  = prefs.getString('username') ?? 'User';
    final email = prefs.getString('email')    ?? '';
    final phone = prefs.getString('phone')    ?? '';
    final isSelf = prefs.getBool('is_self_managed') ?? false;
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => OwnerScreen(username: name, email: email, phone: phone, isSelfManaged: isSelf)),
      (route) => route.isFirst,
    );
  }

  Future<void> _switchToManager() async {
    final prefs    = await SharedPreferences.getInstance();
    final name     = prefs.getString('username') ?? 'User';
    final email    = prefs.getString('email')    ?? '';
    final phone    = prefs.getString('phone')    ?? '';
    final managerId = prefs.getString('user_id') ?? '';
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => ManagerScreen(username: name, email: email, phone: phone, managerId: managerId)),
      (route) => route.isFirst,
    );
  }

  String _getAppBarTitle() {
    switch (currentIndex) {
      case 0:
        return 'PROPIFY';
      case 1:
        return 'MY HOME';
      case 2:
        return 'APPLICATIONS';
      case 3:
        return 'PAYMENT';
      case 4:
        return 'MESSAGES';
      case 5:
        return 'NEARBY';
      default:
        return 'PROPIFY';
    }
  }

  // â”€â”€â”€ BUILD
  @override
  Widget build(BuildContext context) {
    List<Widget> screens = [
      browseScreen(),         // 0 = Renter (Browse)
      MyHomeScreen(
        onTabChange: (index) {
          setState(() => currentIndex = index + 1);
          // PayRentScreen handles its own refresh
        },
      ),                      // 1 = My Home
      myApplicationsScreen(), // 2 = Applications
      payScreen(),            // 3 = Pay
      const ChatManagerScreen(), // 4 = Chat
      nearbyScreen(),         // 5 = Nearby
    ];

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        if (searchController.text.isNotEmpty) {
          searchController.clear();
          searchProperties();
          return;
        }
        if (currentIndex != 0) {
          setState(() => currentIndex = 0);
          return;
        }
        // Guest mode mein back allow karein, logged in mein block karein
        if (widget.isGuest) {
          Navigator.of(context).pop();
          return;
        }

        final now = DateTime.now();
        if (_lastBackPressed == null || now.difference(_lastBackPressed!) > const Duration(seconds: 2)) {
          _lastBackPressed = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("Press back again to exit Propify", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
              backgroundColor: AppColors.primary,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              margin: const EdgeInsets.only(bottom: 20, left: 20, right: 20),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        // If back is pressed again within 2 seconds
        // Exit the app by popping the system navigator
        SystemNavigator.pop();
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawer: _buildRenterDrawer(context),
        backgroundColor: AppColors.bgPage,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          centerTitle: false,
          titleSpacing: 0,
          leading: currentIndex == 0
              ? Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.menu_rounded, color: Color(0xFF212E43), size: 24),
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF212E43), size: 18),
                  onPressed: () {
                    setState(() => currentIndex = 0);
                  },
                ),
          backgroundColor: Colors.white,
          elevation: 0,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: const Color(0xFFE5EFF5)),
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Color(0xFF394965),
                  shape: BoxShape.circle,
                ),
                child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
              ),
              const SizedBox(width: 8),
              Text(
                _getAppBarTitle(),
                style: const TextStyle(
                  color: Color(0xFF212E43),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primary.withOpacity(0.2), width: 1),
                ),
                child: const Text(
                  "Renter",
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 8.5,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (!widget.isGuest)
              const ProfileNavBarIcon(iconColor: AppColors.primary),
            NotificationBadge(
              role: 'renter',
              child: IconButton(
                icon: const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.primary,
                  size: 26,
                ),
                onPressed: () async {
                  if (widget.isGuest) {
                    _showLoginRequired();
                    return;
                  }
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NotificationScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // â”€â”€ Oval Segmented Mood Switcher (Only on Main Screen) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            if (currentIndex == 0)
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F4F7),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: const Color(0xFFE2E9ED), width: 1.2),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      _moodTab(icon: Icons.home_work_rounded,  label: 'Own',    onTap: _switchToOwner),
                      _moodTab(icon: Icons.search_rounded,     label: 'Rent',   onTap: null, isActive: true),
                      _moodTab(icon: Icons.manage_accounts_rounded, label: 'Manage', onTap: _switchToManager),
                    ],
                  ),
                ),
              ),

            // â”€â”€ Current Tab Body â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Expanded(child: screens[currentIndex]),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                spreadRadius: 0,
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: BottomNavigationBar(
            currentIndex: currentIndex,
            onTap: (index) {
              if (widget.isGuest && index != 0) {
                _showLoginRequired();
                return;
              }
              setState(() => currentIndex = index);
              if (index == 2) {
                _refreshApplications();
                BadgeHelper.clearNotificationsByType(role: 'renter', type: 'application');
              }
              if (index == 3) {
                BadgeHelper.clearNotificationsByType(role: 'renter', type: 'rent');
                BadgeHelper.clearNotificationsByType(role: 'renter', type: 'payment');
              }
              // PayRentScreen & ChatManagerScreen handle their own data
              if (index == 4) {} // ChatManagerScreen refreshes itself
              if (index == 5) _enableLocation();
            },
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: Colors.grey,
            showUnselectedLabels: true,
            backgroundColor: Colors.white,
            elevation: 0,
            selectedLabelStyle: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              fontFamily: 'Poppins',
            ),
            unselectedLabelStyle: const TextStyle(fontSize: 10, fontFamily: 'Poppins'),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.search_rounded, size: 22),
                activeIcon: Icon(Icons.search_rounded, size: 22),
                label: "Renter",
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined, size: 22),
                activeIcon: Icon(Icons.home_rounded, size: 22),
                label: "My Home",
              ),
              BottomNavigationBarItem(
                icon: const NotificationBadge(
                  role: 'renter',
                  badgeType: 'application',
                  child: Icon(Icons.description_outlined, size: 22),
                ),
                activeIcon: const NotificationBadge(
                  role: 'renter',
                  badgeType: 'application',
                  child: Icon(Icons.description_rounded, size: 22),
                ),
                label: "Apply",
              ),
              BottomNavigationBarItem(
                icon: const NotificationBadge(
                  role: 'renter',
                  badgeType: 'rent',
                  child: Icon(Icons.payment_outlined, size: 22),
                ),
                activeIcon: const NotificationBadge(
                  role: 'renter',
                  badgeType: 'rent',
                  child: Icon(Icons.payment_rounded, size: 22),
                ),
                label: "Pay",
              ),
              BottomNavigationBarItem(
                icon: const NotificationBadge(
                  role: 'renter',
                  forChat: true,
                  child: Icon(Icons.chat_bubble_outline_rounded, size: 22),
                ),
                activeIcon: const NotificationBadge(
                  role: 'renter',
                  forChat: true,
                  child: Icon(Icons.chat_bubble_rounded, size: 22),
                ),
                label: "Chat",
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.my_location_outlined, size: 22),
                activeIcon: Icon(Icons.my_location_rounded, size: 22),
                label: "Near You",
              ),
            ],
          ),
        ),
      ),
    );
  }
}




