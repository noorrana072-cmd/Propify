import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lottie/lottie.dart';
import 'dart:math';

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
import 'login_screen.dart';
import 'signup_screen.dart';
import 'renter/renter_screen.dart';
import 'admin/admin_screen.dart';
import 'manager/manager_screen.dart';
import 'owner/owner_screen.dart';
import 'vendor/vendor_screen.dart';
import 'api_constants.dart';
import 'firebase_options.dart';
import 'notification_service.dart';
import 'providers/property_provider.dart';
import 'utils/api_cache_helper.dart'; // ✅ ADDED
import 'utils/app_theme.dart';
import 'utils/app_event_bus.dart';

import 'unified_profile_screen.dart';
import 'splash_screen.dart';
import 'widgets/profile_navbar_icon.dart';
import 'unified_favorites_screen.dart' as propify_favs;
import 'unified_notification_screen.dart' as propify_notifs;
import 'manager/notification_screen.dart';
import 'renter/property_detail_screen.dart' as propify_renter_details;
import 'owner/total_assets_screen.dart' as propify_total_assets;
import 'widgets/app_guide_popup.dart';
import 'widgets/skeleton_loaders.dart';
import 'widgets/network_banner.dart';
import 'main.dart';



// Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
// â”€â”€ COLORS â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const kPrimary    = AppTheme.textHead; // Dark text
const kAccent     = AppTheme.accent;   // Accent color
const kAccentAqua = AppTheme.accentTeal;
const kWhite      = AppTheme.cardBg;
const brandGreen  = AppTheme.brandGreen;




// Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â
//  FRONT PAGE  Ã¢â‚¬â€ Zameen-style Home Screen
// Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â
class FrontPage extends StatefulWidget {
  const FrontPage({super.key});
  @override
  State<FrontPage> createState() => _FrontPageState();
}

class _FrontPageState extends State<FrontPage> {
  int _currentIndex = 0;
  bool _loading = true;
  int _bannerIndex = 0;
  bool _loadingProps = true;
  List _latestProps = [];
  List _allProps = [];
  String _searchQuery = '';
  String _sortFilter = 'All';
  String _selectedCategory = 'All';
  String _username = 'User';
  String _email = '';
  String _phone = '';
  final PageController _pageController = PageController();

  double? _userLat;
  double? _userLng;
  double _searchRadiusKm = 10.0;
  final TextEditingController _radiusController = TextEditingController(text: '10.0');
  bool _loadingLocation = false;
  bool _locationLoaded = false;
  List<Map<String, dynamic>> _nearbyProps = [];
  String _geofenceStatus = 'Search properties near your location';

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

  @override
  void initState() {
    super.initState();
    _checkVendorAutoLogin();
    _fetchLatestProperties();
    _checkShowGuide();
  }

  Future<void> _checkShowGuide() async {
    final prefs = await SharedPreferences.getInstance();
    final hideGuide = prefs.getBool('hide_app_guide') ?? false;
    if (!hideGuide && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AppGuidePopup(),
        );
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _radiusController.dispose();
    super.dispose();
  }

  Future<void> _checkVendorAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('role') ?? '';
    
    if (mounted) {
      setState(() {
        _username = prefs.getString('username') ?? 'User';
        _email = prefs.getString('email') ?? '';
        _phone = prefs.getString('phone') ?? '';
      });
    }

    if (role == 'vendor') {
      final id = prefs.getString('user_id') ?? '';
      if (id.isNotEmpty) {
        if (mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => VendorScreen(
                  username: _username,
                  email: _email,
                  phone: _phone,
                  vendorId: id,
                ),
              ),
            );
          });
          return;
        }
      }
    }
    
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _fetchLatestProperties({bool forceRefresh = false}) async {
    setState(() => _loadingProps = _allProps.isEmpty);
    await ApiCacheHelper.fetchWithCache(
      cacheKey: 'renter_properties_cache',
      apiUrl: '${ApiConstants.apiUrl}renter_properties',
      ttlSeconds: 60, // Auto-refresh fresh data every 60 seconds
      forceRefresh: forceRefresh,
      onData: (data) {
        if (!mounted) return;
        final loaded = List.from(data['data'] ?? []);
        loaded.sort((a, b) =>
            (int.tryParse(b['id'].toString()) ?? 0)
                .compareTo(int.tryParse(a['id'].toString()) ?? 0));
        setState(() {
          _allProps = loaded;
          _latestProps = loaded;
          _loadingProps = false;
        });
        if (_locationLoaded && _userLat != null && _userLng != null) {
          _updateRadius(_searchRadiusKm, updateTextField: false);
        }
      },
      onError: (err) {
        if (!mounted) return;
        setState(() => _loadingProps = false);
        if (_allProps.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not load properties. Check connection.'),
              backgroundColor: Colors.red.shade700,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      },
    );
  }

  String _getImageUrl(dynamic property) {
    final url = property['image_url']?.toString() ?? '';
    if (url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return ApiConstants.baseUrl + url;
  }

  String _formatPrice(dynamic val) {
    if (val == null) return 'Rs 0';
    try {
      final d = double.tryParse(val.toString().replaceAll(',', '')) ?? 0;
      return NumberFormat.currency(symbol: 'Rs ', decimalDigits: 0).format(d);
    } catch (_) {
      return 'Rs $val';
    }
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _filterProperties() {
    List result = _allProps;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((p) {
        final t = p['title']?.toString().toLowerCase() ?? '';
        final c = p['city']?.toString().toLowerCase() ?? '';
        final amt = p['rent_amount']?.toString() ?? '';
        return t.contains(q) || c.contains(q) || amt.contains(q);
      }).toList();
    }

    if (_selectedCategory != 'All') {
      final cat = _selectedCategory.toLowerCase();
      result = result.where((p) {
        final t = p['title']?.toString().toLowerCase() ?? '';
        if (cat == 'apartment') {
          return t.contains('apartment') || t.contains('flat') || t.contains('studio');
        } else if (cat == 'house') {
          return t.contains('house') || t.contains('villa') || t.contains('home') || t.contains('detached');
        } else if (cat == 'bungalow') {
          return t.contains('bungalow') || t.contains('cottage');
        } else if (cat == 'land') {
          return t.contains('land') || t.contains('plot');
        }
        return true;
      }).toList();
    }

    if (_sortFilter == 'Low to High') {
      result.sort((a, b) => (double.tryParse(a['rent_amount']?.toString().replaceAll(',','') ?? '0') ?? 0)
          .compareTo(double.tryParse(b['rent_amount']?.toString().replaceAll(',','') ?? '0') ?? 0));
    } else if (_sortFilter == 'High to Low') {
      result.sort((a, b) => (double.tryParse(b['rent_amount']?.toString().replaceAll(',','') ?? '0') ?? 0)
          .compareTo(double.tryParse(a['rent_amount']?.toString().replaceAll(',','') ?? '0') ?? 0));
    }

    setState(() => _latestProps = result);
  }

  Widget _buildBanner() {
    if (_loadingProps) {
      return const PropertyCardSkeleton(horizontal: true);
    }

    if (_latestProps.isEmpty) {
      return Container(
        height: 190,
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: brandGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: Text('No properties available',
              style: TextStyle(color: brandGreen, fontWeight: FontWeight.w600)),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 190,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _latestProps.length,
            onPageChanged: (i) => setState(() => _bannerIndex = i),
            itemBuilder: (_, i) {
              final prop    = _latestProps[i];
              final imgUrl  = _getImageUrl(prop);
              final isRented = (prop['status']?.toString().toLowerCase() == 'rented' || prop['status']?.toString().toLowerCase() == 'occupied');

              return GestureDetector(
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  final id = prefs.getString('user_id') ?? '';
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => propify_renter_details.PropertyDetailScreen(
                        propertyId: prop['id'].toString(),
                        baseUrl: ApiConstants.baseUrl,
                        isGuest: id.isEmpty,
                      ),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.grey[200],
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: imgUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: imgUrl,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => _bannerPlaceholder(),
                                errorWidget: (_, __, ___) => _bannerPlaceholder(),
                              )
                            : _bannerPlaceholder(),
                      ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.transparent, Colors.black54],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: brandGreen,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('POPULAR',
                              style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isRented ? Colors.red : brandGreen,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isRented ? 'Rented' : 'Available',
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 14,
                        left: 14,
                        right: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              prop['title']?.toString() ?? '',
                              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_formatPrice(prop['rent_amount'])} / month',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _latestProps.length,
            (i) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width:  _bannerIndex == i ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: _bannerIndex == i ? brandGreen : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _bannerPlaceholder() => Container(
        color: brandGreen.withOpacity(0.12),
        child: const Center(
          child: Icon(Icons.apartment_rounded, size: 60, color: brandGreen),
        ),
      );

  // Ã¢â€â‚¬Ã¢â€â‚¬ Geofencing Distance & Calculations Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) * cos(lat2 * pi / 180) *
            sin(dLon / 2) * sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  void _updateRadius(double newRadius, {bool updateTextField = true}) {
    setState(() {
      _searchRadiusKm = newRadius;
      if (updateTextField) {
        _radiusController.text = newRadius.toStringAsFixed(1);
      }
    });
    if (_locationLoaded && _userLat != null && _userLng != null) {
      final resolved = <Map<String, dynamic>>[];
      for (var rawProp in _allProps) {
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
          final dist = _distanceKm(_userLat!, _userLng!, lat, lng);
          p['distance_km'] = dist;
          resolved.add(p);
        }
      }

      List<Map<String, dynamic>> filtered = resolved
          .where((p) => (p['distance_km'] as double) <= _searchRadiusKm)
          .toList();

      filtered.sort((a, b) => (a['distance_km'] as double).compareTo(b['distance_km'] as double));

      setState(() {
        _nearbyProps = filtered;
        _geofenceStatus = '${filtered.length} properties found within ${_searchRadiusKm.toStringAsFixed(1)} km';
      });
    }
  }

  Future<void> _fetchNearbyProperties() async {
    setState(() => _loadingLocation = true);

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _loadingLocation = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable GPS/Location service'), backgroundColor: Colors.amber),
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _loadingLocation = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied'), backgroundColor: Colors.red),
        );
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      setState(() => _loadingLocation = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location permanently denied Ã¢â‚¬â€ open Settings'), backgroundColor: Colors.red),
      );
      await Geolocator.openAppSettings();
      return;
    }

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
            latitude: 31.5204, // Default to Lahore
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
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Using default location (GPS inactive)'), backgroundColor: Colors.orange),
            );
          }
        }
      }

      _userLat = pos.latitude;
      _userLng = pos.longitude;

      final resolved = <Map<String, dynamic>>[];
      
      if (_allProps.isEmpty) {
        await _fetchLatestProperties();
      }

      for (var rawProp in _allProps) {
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

      List<Map<String, dynamic>> filtered = resolved
          .where((p) => (p['distance_km'] as double) <= _searchRadiusKm)
          .toList();

      filtered.sort((a, b) => (a['distance_km'] as double).compareTo(b['distance_km'] as double));

      setState(() {
        _nearbyProps = filtered;
        _geofenceStatus = '${filtered.length} properties found within ${_searchRadiusKm.toStringAsFixed(1)} km';
        _locationLoaded = true;
        _loadingLocation = false;
      });

    } catch (e) {
      setState(() => _loadingLocation = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not get location: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Widget _buildGeofencingHeader() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF212E43).withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
        border: const Border(
          bottom: BorderSide(
            color: Color(0xFFE5EFF5),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Row(
            children: [
              Builder(
                builder: (context) => Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F9FA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.menu_rounded, color: Color(0xFF212E43), size: 24),
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                ),
              ),
              const SizedBox(width: 15),
              const Text(
                'NEAR YOU',
                style: TextStyle(
                  color: Color(0xFF212E43),
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  fontFamily: 'Poppins',
                ),
              ),
              const Spacer(),
              const ProfileNavBarIcon(iconColor: Color(0xFF394965)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRadiusSelectorCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(18.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5EFF5), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF212E43).withOpacity(0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            )
          ]
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Search Radius",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF212E43),
                    fontFamily: 'Poppins',
                  ),
                ),
                Row(
                  children: [
                    SizedBox(
                      width: 70,
                      height: 35,
                      child: TextField(
                        controller: _radiusController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF394965),
                          fontFamily: 'Poppins',
                        ),
                        decoration: InputDecoration(
                          contentPadding: EdgeInsets.zero,
                          focusedBorder: OutlineInputBorder(
                            borderSide: const BorderSide(color: Color(0xFF394965), width: 1.5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: const Color(0xFF394965).withOpacity(0.4)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onChanged: (val) {
                          final parsed = double.tryParse(val);
                          if (parsed != null && parsed > 0) {
                            _updateRadius(parsed, updateTextField: false);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      "km",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF394965),
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: const Color(0xFF394965),
                inactiveTrackColor: const Color(0xFF394965).withOpacity(0.15),
                thumbColor: const Color(0xFF394965),
                overlayColor: const Color(0xFF394965).withOpacity(0.2),
                valueIndicatorColor: const Color(0xFF394965),
                valueIndicatorTextStyle: const TextStyle(color: Colors.white),
              ),
              child: Slider(
                value: _searchRadiusKm.clamp(1.0, max(100.0, _searchRadiusKm)),
                min: 1.0,
                max: max(100.0, _searchRadiusKm),
                label: "${_searchRadiusKm.round()} km",
                onChanged: (newVal) => _updateRadius(newVal),
              ),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [5.0, 10.0, 20.0, 50.0].map((radius) {
                final isSelected = _searchRadiusKm.round() == radius.round();
                return ChoiceChip(
                  label: Text("${radius.round()} km"),
                  selected: isSelected,
                  selectedColor: const Color(0xFF394965),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF7A8899),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    fontFamily: 'Poppins',
                  ),
                  backgroundColor: const Color(0xFFF4F9FA),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  onSelected: (selected) {
                    if (selected) {
                      _updateRadius(radius);
                    }
                  },
                );
              }).toList(),
            ),
            const Divider(height: 24, color: Color(0xFFE5EFF5)),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF394965).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.my_location,
                    color: Color(0xFF394965),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "My Coordinates",
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF7A8899),
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _userLat != null && _userLng != null
                            ? "${_userLat!.toStringAsFixed(4)}, ${_userLng!.toStringAsFixed(4)}"
                            : "Not obtained yet",
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF212E43),
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _loadingLocation ? null : _fetchNearbyProperties,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF394965),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    elevation: 0,
                  ),
                  icon: _loadingLocation
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.refresh, size: 16),
                  label: Text(
                    _loadingLocation ? "Locating..." : "Update",
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationStatusRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFBACBD4).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(Icons.explore_outlined, size: 18, color: Color(0xFF394965)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _geofenceStatus,
                style: const TextStyle(
                  color: Color(0xFF212E43),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationAccessPlaceholder() {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.location_off_outlined,
            size: 64,
            color: const Color(0xFFBACBD4).withOpacity(0.8),
          ),
          const SizedBox(height: 16),
          const Text(
            "Location Access Required",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF212E43),
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Enable location to discover rental properties near you.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: const Color(0xFF7A8899),
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _fetchNearbyProperties,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF394965),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              elevation: 0,
            ),
            child: const Text(
              "Enable Location",
              style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoPropsPlaceholder() {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 64,
            color: const Color(0xFFBACBD4).withOpacity(0.8),
          ),
          const SizedBox(height: 16),
          const Text(
            "No Properties Nearby",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF212E43),
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "No rentals found within ${_searchRadiusKm.toStringAsFixed(1)} km. Try expanding your search radius using the slider or text box above.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: const Color(0xFF7A8899),
              fontFamily: 'Poppins',
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildNearbyPropsListItems() {
    return _nearbyProps.map((prop) {
      final imgUrl = _getImageUrl(prop);
      final distance = prop['distance_km'] as double;
      final isRented = (prop['status']?.toString().toLowerCase() == 'rented' || prop['status']?.toString().toLowerCase() == 'occupied');

      return GestureDetector(
        onTap: () async {
          final prefs = await SharedPreferences.getInstance();
          final id = prefs.getString('user_id') ?? '';
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => propify_renter_details.PropertyDetailScreen(
                propertyId: prop['id'].toString(),
                baseUrl: ApiConstants.baseUrl,
                isGuest: id.isEmpty,
              ),
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5EFF5), width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF212E43).withOpacity(0.04),
                blurRadius: 14,
                offset: const Offset(0, 5),
              )
            ]
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(19),
                  bottomLeft: Radius.circular(19),
                ),
                child: SizedBox(
                  width: 110,
                  height: 110,
                  child: imgUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: imgUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => _bannerPlaceholder(),
                          errorWidget: (_, __, ___) => _bannerPlaceholder(),
                        )
                      : _bannerPlaceholder(),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              prop['title']?.toString() ?? '',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF212E43),
                                fontFamily: 'Poppins',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isRented ? const Color(0xFFF15A4A) : const Color(0xFF394965),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isRented ? 'Rented' : 'Available',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 12, color: Color(0xFFBACBD4)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              prop['city']?.toString() ?? 'Unknown location',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF7A8899), fontFamily: 'Poppins'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${_formatPrice(prop['rent_amount'])}/m',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFF15A4A),
                              fontFamily: 'Poppins',
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(
                                Icons.directions_walk_rounded,
                                size: 14,
                                color: Color(0xFF394965),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                "${distance.toStringAsFixed(1)} km",
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF394965),
                                  fontFamily: 'Poppins',
                                ),
                              ),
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
    }).toList();
  }

  Widget _buildGeofencingView() {
    return Column(
      children: [
        _buildGeofencingHeader(),
        Expanded(
          child: _loadingLocation
              ? ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: 4,
                  itemBuilder: (_, __) => const PropertyCardSkeleton(),
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    _buildRadiusSelectorCard(),
                    _buildLocationStatusRow(),
                    if (!_locationLoaded)
                      _buildLocationAccessPlaceholder()
                    else if (_nearbyProps.isEmpty)
                      _buildNoPropsPlaceholder()
                    else
                      ..._buildNearbyPropsListItems(),
                  ],
                ),
        ),
      ],
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ handle role navigation Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Future<void> _handleRoleNavigation(String targetRole) async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('user_id');

    if (id != null && id.isNotEmpty) {
      final userRole = prefs.getString('role') ?? '';
      
      // Allow guest access for renter, but if they want to access owner/manager/vendor, they must have it in their roles string.
      // Even for renter, if they are logged in, we should probably just let them in. The prompt is for roles they don't have.
      if (!userRole.contains(targetRole) && targetRole != 'renter') {
        _promptAddRole(targetRole);
        return;
      }

      // User is logged in, pass their details to the selected dashboard
      final name   = prefs.getString('username') ?? 'User';
      final email  = prefs.getString('email')    ?? '';
      final phone  = prefs.getString('phone')    ?? '';
      final isSelf = prefs.getBool('is_self_managed') ?? false;

      Widget next;
      if (targetRole == 'owner') {
        next = OwnerScreen(username: name, email: email, phone: phone, isSelfManaged: isSelf);
      } else if (targetRole == 'manager') {
        next = ManagerScreen(username: name, email: email, phone: phone, managerId: id);
      } else if (targetRole == 'vendor') {
        next = VendorScreen(username: name, email: email, phone: phone, vendorId: id);
      } else {
        next = RenterScreen(username: name, email: email, phone: phone);
      }
      
      if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => next));
    } else {
      // Not logged in
      if (targetRole == 'renter') {
        if (mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const RenterScreen(
            username: "Guest User",
            email: "guest@property.com",
            phone: "",
            isGuest: true,
          )));
        }
      } else {
        // Owner and Manager must login first
        _goLogin();
      }
    }
  }

  void _goLogin()  => Navigator.push(context, _pageRoute(const LoginScreen()));

  void _promptAddRole(String targetRole) async {
    final prefs = await SharedPreferences.getInstance();
    final currentRoleStr = prefs.getString('role') ?? 'renter';
    final userId = prefs.getString('user_id') ?? '';
    final name = prefs.getString('username') ?? 'User';
    final email = prefs.getString('email') ?? '';
    final phone = prefs.getString('phone') ?? '';
    final isSelf = prefs.getBool('is_self_managed') ?? false;

    List<String> selectedRoles = currentRoleStr
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    // Pre-select the target role
    if (!selectedRoles.contains(targetRole)) {
      selectedRoles.add(targetRole);
    }

    if (!mounted) return;

    final roleLabels = {
      'renter': 'Renter',
      'owner': 'Owner',
      'manager': 'Manager',
    };

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            bool isSaving = false;

            Widget buildRoleCheckbox(String label, String value) {
              final isSelected = selectedRoles.contains(value);
              return GestureDetector(
                onTap: isSaving
                    ? null
                    : () {
                        setDialogState(() {
                          if (isSelected) {
                            selectedRoles.remove(value);
                          } else {
                            selectedRoles.add(value);
                          }
                        });
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF2CA363).withOpacity(0.08)
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF2CA363)
                          : Colors.grey.shade200,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF2CA363)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF2CA363)
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 16)
                            : null,
                      ),
                      const SizedBox(width: 14),
                      Icon(
                        value == 'renter'
                            ? Icons.search_rounded
                            : value == 'owner'
                                ? Icons.home_work_outlined
                                : Icons.admin_panel_settings_outlined,
                        color: isSelected
                            ? const Color(0xFF2CA363)
                            : Colors.grey.shade500,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? const Color(0xFF2CA363)
                              : Colors.black87,
                        ),
                      ),
                      const Spacer(),
                      if (value == targetRole && !currentRoleStr.contains(targetRole))
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2CA363).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'NEW',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2CA363),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              titlePadding:
                  const EdgeInsets.only(left: 24, right: 24, top: 24),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              actionsPadding:
                  const EdgeInsets.only(left: 24, right: 24, bottom: 20),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2CA363).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.person_add_alt_1_rounded,
                            color: Color(0xFF2CA363), size: 24),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text("Add & Manage Roles",
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 18)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "You don't have the '${roleLabels[targetRole] ?? targetRole}' role yet. Select your roles below and save to continue.",
                    style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                        fontWeight: FontWeight.w400),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  buildRoleCheckbox("Renter", "renter"),
                  buildRoleCheckbox("Owner", "owner"),
                  buildRoleCheckbox("Manager", "manager"),
                ],
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            isSaving ? null : () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text("Cancel",
                            style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                if (selectedRoles.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          "Please select at least one role"),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                setDialogState(() => isSaving = true);

                                try {
                                  final newRolesStr =
                                      selectedRoles.join(",");

                                  final res = await http.post(
                                    Uri.parse(
                                        "${ApiConstants.apiUrl}update_roles"),
                                    headers: {
                                      "Accept": "application/json",
                                      "Content-Type": "application/json"
                                    },
                                    body: jsonEncode({
                                      "user_id": userId,
                                      "role": newRolesStr,
                                    }),
                                  );

                                  if (!mounted) return;
                                  Navigator.pop(ctx);

                                  final data = jsonDecode(res.body);
                                  if (res.statusCode == 200 &&
                                      data["status"] == true) {
                                    await prefs.setString(
                                        'role', newRolesStr);

                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            "'${roleLabels[targetRole]}' role added successfully!"),
                                        backgroundColor:
                                            const Color(0xFF2CA363),
                                      ),
                                    );

                                    // Navigate directly to the target role dashboard
                                    Widget next;
                                    if (targetRole == 'owner') {
                                      next = OwnerScreen(
                                          username: name,
                                          email: email,
                                          phone: phone,
                                          isSelfManaged: isSelf);
                                    } else if (targetRole == 'manager') {
                                      next = ManagerScreen(
                                          username: name,
                                          email: email,
                                          phone: phone,
                                          managerId: userId);
                                    } else if (targetRole == 'vendor') {
                                      next = VendorScreen(
                                          username: name,
                                          email: email,
                                          phone: phone,
                                          vendorId: userId);
                                    } else {
                                      next = RenterScreen(
                                          username: name,
                                          email: email,
                                          phone: phone);
                                    }

                                    if (mounted) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) => next),
                                      );
                                    }
                                  } else {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(data["message"] ??
                                            "Failed to update roles"),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (!mounted) return;
                                  setDialogState(
                                      () => isSaving = false);
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content:
                                          Text("Network Error. Try again."),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2CA363),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Text("Save & Continue",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  // â”€â”€ Role Mood Switcher Bar â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildRoleMoodBar() {
    final moods = [
      {
        'label': 'Rent',
        'icon': Icons.search_rounded,
        'role': 'renter',
        'color': const Color(0xFF2CA363),
      },
      {
        'label': 'Own',
        'icon': Icons.home_work_rounded,
        'role': 'owner',
        'color': const Color(0xFF394965),
      },
      {
        'label': 'Manage',
        'icon': Icons.admin_panel_settings_rounded,
        'role': 'manager',
        'color': const Color(0xFF00ACC1),
      },
    ];

    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        ),
        child: Row(
          children: moods.map((mood) {
            final role = mood['role'] as String;
            final icon = mood['icon'] as IconData;
            final label = mood['label'] as String;
            final color = mood['color'] as Color;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: GestureDetector(
                  onTap: () => _handleRoleNavigation(role),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: color, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: const TextStyle(
                            color: Color(0xFF212E43),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Drawer();
        final prefs = snapshot.data!;
        final userId = prefs.getString('user_id');
        final isLoggedIn = userId != null && userId.isNotEmpty;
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
                          _goLogin();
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
                      // Avatar + name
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

              // â”€â”€â”€ ROLE SWITCH (visible only when logged in) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              if (isLoggedIn)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5EFF5)),
                    boxShadow: [BoxShadow(color: const Color(0xFF212E43).withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    children: [
                      _drawerRoleChip(Icons.search_rounded, 'Renter', () {
                        Navigator.pop(context);
                        _handleRoleNavigation('renter');
                      }, const Color(0xFF2CA363)),
                      _drawerRoleChip(Icons.home_work_rounded, 'Seller', () {
                        Navigator.pop(context);
                        _handleRoleNavigation('owner');
                      }, const Color(0xFF394965)),
                      _drawerRoleChip(Icons.admin_panel_settings_rounded, 'Manager', () {
                        Navigator.pop(context);
                        _handleRoleNavigation('manager');
                      }, const Color(0xFF6B4FA8)),
                    ],
                  ),
                ),

              // â”€â”€â”€ LIST ITEMS â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _drawerSection('EXPLORE'),
                    _drawerItem(Icons.space_dashboard_rounded, "Main Dashboard", const Color(0xFF394965), () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 0);
                    }),
                    _drawerItem(Icons.location_on_rounded, "Near You", const Color(0xFF2CA363), () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 1);
                    }),
                    const SizedBox(height: 4),
                    _drawerSection('ACCOUNT'),
                    _drawerItem(Icons.person_rounded, "My Profile", const Color(0xFF394965), () {
                      Navigator.pop(context);
                      if (!isLoggedIn) { _goLogin(); return; }
                      Navigator.push(context, MaterialPageRoute(builder: (_) => UnifiedProfileScreen(username: name, email: email, phone: phone)));
                    }),
                    _drawerItem(Icons.favorite_rounded, "Saved Properties", const Color(0xFFF15A4A), () {
                      Navigator.pop(context);
                      if (!isLoggedIn) { _goLogin(); return; }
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
                    Text(
                      'Propify v1.0 â€¢ ',
                      style: TextStyle(color: const Color(0xFFBACBD4), fontSize: 11, fontFamily: 'Poppins'),
                    ),
                    Text(
                      'own, rent, relax',
                      style: TextStyle(color: const Color(0xFF394965).withOpacity(0.6), fontSize: 11, fontStyle: FontStyle.italic, fontFamily: 'Poppins'),
                    ),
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
      padding: const EdgeInsets.only(left: 12, bottom: 8, top: 12),
      child: Text(
        title,
        style: const TextStyle(color: Color(0xFFBACBD4), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5, fontFamily: 'Poppins'),
      ),
    );
  }

  Widget _drawerRoleChip(IconData icon, String label, VoidCallback onTap, Color color) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color, fontFamily: 'Poppins')),
            ],
          ),
        ),
      ),
    );
  }


  Widget _drawerItem(IconData icon, String title, Color color, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF212E43), fontFamily: 'Poppins')),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        hoverColor: color.withOpacity(0.05),
        splashColor: color.withOpacity(0.08),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF4F9FA),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF394965))),
      );
    }
    return RenterScreen(
      username: _username,
      email: _email,
      phone: _phone,
      isGuest: _username == 'User' || _email.isEmpty,
    );
  }

  Widget _buildBody() {
    if (_currentIndex == 1) {
      return _buildGeofencingView();
    }
    return Column(
      children: [
        // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
        // TOP HEADER â€” Premium Light Theme
        // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF212E43).withOpacity(0.04),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
            border: const Border(
              bottom: BorderSide(
                color: Color(0xFFE5EFF5),
                width: 1,
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  // Menu Icon
                  Builder(
                    builder: (context) => Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F9FA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.menu_rounded, color: Color(0xFF212E43), size: 24),
                        onPressed: () => Scaffold.of(context).openDrawer(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Logo + Slogan
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Color(0xFF394965),
                              shape: BoxShape.circle,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                'assets/icons/app_icon.png',
                                width: 14,
                                height: 14,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'PROPIFY',
                            style: TextStyle(
                              color: Color(0xFF212E43),
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'own, rent, relax',
                        style: TextStyle(
                          color: Color(0xFF7A8899),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Action Icons Grouped Together
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F9FA),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Notification Icon
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          icon: NotificationBadge(
                            role: 'owner', // Default role for total notifications
                            child: const Icon(Icons.notifications_none_rounded, color: Color(0xFF394965), size: 22),
                          ),
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const propify_notifs.UnifiedNotificationScreen()));
                          },
                        ),
                        const SizedBox(width: 4),
                        // Profile Icon
                        const ProfileNavBarIcon(iconColor: Colors.white),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // ROLE MOOD CHIPS â€” SELLER / OWNER / MANAGER
        _buildRoleMoodBar(),

        // SEARCH BAR
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE5EFF5), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF212E43).withOpacity(0.04),
                  spreadRadius: 0,
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: TextField(
              onChanged: (val) {
                setState(() => _searchQuery = val);
                _filterProperties();
              },
              style: const TextStyle(color: Color(0xFF212E43), fontSize: 14, fontFamily: 'Poppins'),
              decoration: InputDecoration(
                hintText: "Search by city, title or price...",
                hintStyle: const TextStyle(color: Color(0xFFBACBD4), fontSize: 13, fontFamily: 'Poppins'),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF394965)),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Color(0xFFBACBD4)),
                        onPressed: () {
                          setState(() => _searchQuery = '');
                          _filterProperties();
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
            ),
          ),
        ),

        // SORT CHIPS
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Low to High', 'High to Low'].map((opt) {
                final isActive = _sortFilter == opt;
                return GestureDetector(
                  onTap: () {
                    setState(() => _sortFilter = opt);
                    _filterProperties();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isActive ? const Color(0xFF394965) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isActive ? const Color(0xFF394965) : const Color(0xFFD5E0E7),
                        width: 1.2,
                      ),
                      boxShadow: isActive
                          ? [BoxShadow(color: const Color(0xFF394965).withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 3))]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (opt == 'Low to High')
                          Icon(Icons.arrow_upward_rounded, size: 13, color: isActive ? Colors.white : const Color(0xFF7A8899)),
                        if (opt == 'High to Low')
                          Icon(Icons.arrow_downward_rounded, size: 13, color: isActive ? Colors.white : const Color(0xFF7A8899)),
                        if (opt != 'All') const SizedBox(width: 4),
                        Text(
                          opt,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isActive ? Colors.white : const Color(0xFF7A8899),
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        // PROPERTIES GRID
        Expanded(
          child: _loadingProps
              ? ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: 4,
                  itemBuilder: (_, __) => const PropertyCardSkeleton(),
                )
              : _latestProps.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Lottie.asset('assets/Home.json', width: 200, height: 200, fit: BoxFit.contain, repeat: false),
                          const Text("No properties found", style: TextStyle(color: Color(0xFF7A8899), fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 0.72,
                      ),
                      itemCount: _latestProps.length,
                      itemBuilder: (context, index) {
                        final prop = _latestProps[index];
                        final imgUrl = _getImageUrl(prop);
                        final isRented = (prop['status']?.toString().toLowerCase() == 'rented' ||
                            prop['status']?.toString().toLowerCase() == 'occupied');
                        return GestureDetector(
                          onTap: () async {
                            final prefs = await SharedPreferences.getInstance();
                            final id = prefs.getString('user_id') ?? '';
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => propify_renter_details.PropertyDetailScreen(
                                  propertyId: prop['id'].toString(),
                                  baseUrl: ApiConstants.baseUrl,
                                  isGuest: id.isEmpty,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFE5EFF5), width: 1),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF212E43).withOpacity(0.04),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                                      child: SizedBox(
                                        height: 120,
                                        width: double.infinity,
                                        child: imgUrl.isNotEmpty
                                            ? CachedNetworkImage(
                                                imageUrl: imgUrl,
                                                fit: BoxFit.cover,
                                                placeholder: (_, __) => _bannerPlaceholder(),
                                                errorWidget: (_, __, ___) => _bannerPlaceholder(),
                                              )
                                            : _bannerPlaceholder(),
                                      ),
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isRented ? const Color(0xFFF15A4A) : const Color(0xFF394965),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          isRented ? 'Rented' : 'Available',
                                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        prop['title']?.toString() ?? '',
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF212E43), fontFamily: 'Poppins'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.location_on_outlined, size: 12, color: Color(0xFFBACBD4)),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              prop['city']?.toString() ?? 'Unknown location',
                                              style: const TextStyle(fontSize: 11, color: Color(0xFF7A8899), fontFamily: 'Poppins'),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        '${_formatPrice(prop['rent_amount'])}/m',
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFFF15A4A), fontFamily: 'Poppins'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
}
}

// Ã¢â€â‚¬Ã¢â€â‚¬ page transition (slide up) Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
PageRoute _pageRoute(Widget page) => PageRouteBuilder(
      pageBuilder: (_, a, __) => page,
      transitionsBuilder: (_, a, __, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child,
      ),
      transitionDuration: const Duration(milliseconds: 380),
    );



