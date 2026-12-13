import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'apply_for_rent_screen.dart';
import 'renter_chat_detail_screen.dart';
import '../login_screen.dart';
import '../utils/api_cache_helper.dart';

// ============================================================
// Scandinavian Navy/Coral Professional Theme
// ============================================================
class AppColors {
  static const Color primary = Color(0xFF394965); // Primary Navy
  static const Color primaryDark = Color(0xFF212E43); // Dark Navy
  static const Color accent = Color(0xFFF15A4A); // Coral Accent
  static const Color accentLight = Color(0xFFEEF3F7); // Soft Blue Highlight
  static const Color highlight = Color(0xFFBACBD4); // Light Blue-Grey
  static const Color danger = Color(0xFFF15A4A); // Coral Red
  static const Color success = Color(0xFF394965); // Navy
  static const Color warning = Color(0xFFFAAD14); // Amber
  static const Color bgPage = Color(0xFFF4F9FA); // Light Background
  static const Color bgCard = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF212E43); // Dark Navy
  static const Color textSecondary = Color(0xFF7A8899); // Muted Blue-Grey
  static const Color divider = Color(0xFFE5EFF5); // Soft Divider

  static LinearGradient get appBarGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF394965), Color(0xFF212E43)],
  );
}

class PropertyDetailScreen extends StatefulWidget {
  final String propertyId;
  final String baseUrl;

  const PropertyDetailScreen({
    super.key,
    required this.propertyId,
    required this.baseUrl,
    this.isGuest = false,
  });

  final bool isGuest;

  @override
  State<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends State<PropertyDetailScreen>
    with SingleTickerProviderStateMixin {
  int currentImageIndex = 0;
  List<String> propertyImages = [];
  String? primaryImage;
  List<Map<String, dynamic>> otherImages = [];
  Map<String, dynamic> propertyData = {};
  List<dynamic> amenitiesList = [];
  bool isLoading = true;
  bool isError = false;
  String errorMessage = '';

  late MapController mapController;
  LatLng? propertyLocation;
  String renterId = '';
  bool hasApplied = false;
  String? applicationStatus;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    mapController = MapController();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _getRenterId();
    // Always clear property detail cache on open to get fresh application status
    await _clearPropertyDetailCache();
    await fetchPropertyDetails();
  }

  Future<void> _clearPropertyDetailCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('property_detail_${widget.propertyId}');
    } catch (_) {}
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _getRenterId() async {
    if (widget.isGuest) {
      setState(() => renterId = '');
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      String? userId = prefs.getString('user_id');
      setState(() => renterId = userId ?? '');
    } catch (e) {
      setState(() => renterId = '');
    }
  }

  void _showGuestLoginDialog() {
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
                  color: AppColors.accent.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_person_rounded,
                  color: AppColors.accent,
                  size: 38,
                ),
              ),
              const SizedBox(height: 20),
              // Header title
              const Text(
                "Authentication Required",
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              // Message
              Text(
                "Please create an account or sign in first to apply or start chatting with property owners.",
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

  Future<void> fetchPropertyDetails() async {
    if (propertyData == null || propertyData.isEmpty) {
      setState(() {
        isLoading = true;
        isError = false;
      });
    }

    try {
      final apiUrl = '${widget.baseUrl}api/renter_property_detail';
      final body = {'property_id': widget.propertyId};
      if (renterId.isNotEmpty) {
        body['renter_id'] = renterId;
      }

      await ApiCacheHelper.fetchWithCache(
        cacheKey: "property_detail_${widget.propertyId}",
        apiUrl: apiUrl,
        isPost: true,
        data: body,
        onData: (jsonResponse) {
          if (!mounted) return;
          if (jsonResponse['status'] == true) {
            setState(() {
              propertyData = jsonResponse['data']['property'];
              amenitiesList = jsonResponse['data']['amenities'] ?? [];
              hasApplied = jsonResponse['data']['has_applied'] ?? false;
              applicationStatus = jsonResponse['data']['application_status'];

              if (propertyData['latitude'] != null &&
                  propertyData['longitude'] != null &&
                  propertyData['latitude'].toString().isNotEmpty &&
                  propertyData['longitude'].toString().isNotEmpty) {
                double lat =
                    double.tryParse(propertyData['latitude'].toString()) ?? 0.0;
                double lng =
                    double.tryParse(propertyData['longitude'].toString()) ?? 0.0;
                if (lat != 0.0 && lng != 0.0) {
                  propertyLocation = LatLng(lat, lng);
                }
              }

              var primaryImg = jsonResponse['data']['primary_image'];
              if (primaryImg != null && primaryImg['image_url'] != null) {
                primaryImage =
                    widget.baseUrl + primaryImg['image_url'].toString();
              }

              otherImages.clear();
              var otherImgs = jsonResponse['data']['other_images'];
              if (otherImgs != null && otherImgs is List) {
                for (var img in otherImgs) {
                  String imgUrl = img['image_url']?.toString() ?? '';
                  if (imgUrl.isNotEmpty) {
                    otherImages.add({
                      'url': widget.baseUrl + imgUrl,
                      'isPrimary': false,
                    });
                  }
                }
              }

              propertyImages.clear();
              if (primaryImage != null && primaryImage!.isNotEmpty) {
                propertyImages.add(primaryImage!);
              }
              for (var img in otherImages) {
                propertyImages.add(img['url']);
              }
              if (propertyImages.isEmpty) {
                propertyImages.add(
                  'https://via.placeholder.com/800x400?text=No+Image',
                );
              }

              isLoading = false;
              isError = false;
            });
            _animController.forward();
          } else {
            if (propertyData == null || propertyData.isEmpty) {
              setState(() {
                isError = true;
                errorMessage =
                    jsonResponse['message'] ?? 'Failed to load property details';
                isLoading = false;
              });
            }
          }
        },
        onError: (err) {
          if (mounted && (propertyData == null || propertyData.isEmpty)) {
            setState(() {
              isError = true;
              errorMessage = 'Network error: Please check your internet connection';
              isLoading = false;
            });
          }
        }
      );
    } catch (e) {
      if (mounted && (propertyData == null || propertyData.isEmpty)) {
        setState(() {
          isError = true;
          errorMessage = 'Network error: Please check your internet connection';
          isLoading = false;
        });
      }
    }
  }

  Future<void> _openInMaps() async {
    if (propertyLocation != null) {
      final url =
          'https://www.google.com/maps/search/?api=1&query=${propertyLocation!.latitude},${propertyLocation!.longitude}';
      try {
        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Could not open maps: $e')));
        }
      }
    }
  }

  void _showModernSnackBar(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showAlreadyRentedDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.lock_rounded, color: AppColors.danger, size: 28),
            SizedBox(width: 10),
            Text(
              'Already Rented',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        content: const Text(
          'This property is already rented. You cannot submit a new application for this property.',
          style: TextStyle(fontSize: 15, height: 1.4, color: AppColors.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'OK',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // â”€â”€â”€ LOADING STATE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildLoadingState() {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        iconTheme: const IconThemeData(color: Color(0xFF394965)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF394965)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 36, height: 36,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white, shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4)]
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
                  const Text('Property Details',
                    style: TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 16),
                    overflow: TextOverflow.ellipsis
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF394965).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF394965).withOpacity(0.3), width: 1),
                    ),
                    child: const Text(
                      "Renter",
                      style: TextStyle(
                        color: Color(0xFF394965),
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
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF394965).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const CircularProgressIndicator(
                color: Color(0xFF394965),
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Loading Property Details...',
              style: TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // â”€â”€â”€ ERROR STATE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildErrorState() {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        iconTheme: const IconThemeData(color: Color(0xFF394965)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF394965)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 36, height: 36,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white, shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4)]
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
                  const Text('Property Details',
                    style: TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 16),
                    overflow: TextOverflow.ellipsis
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF394965).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF394965).withOpacity(0.3), width: 1),
                    ),
                    child: const Text(
                      "Renter",
                      style: TextStyle(
                        color: Color(0xFF394965),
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
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90, height: 90,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFEBEE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: AppColors.danger,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Oops! Something went wrong',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                errorMessage,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: () {
                  _getRenterId();
                  fetchPropertyDetails();
                },
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                label: const Text(
                  'Try Again',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF394965),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(50),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return _buildLoadingState();
    if (isError) return _buildErrorState();

    final stat = propertyData["status"]?.toString().toLowerCase() ?? "";
    final isRented = stat == "rented" || stat == "occupied";

    final rentAmount =
        double.tryParse(propertyData['rent_amount']?.toString() ?? '0') ?? 0;
    final price = NumberFormat.currency(
      symbol: 'Rs ',
      decimalDigits: 0,
    ).format(rentAmount);

    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: CustomScrollView(
          slivers: [
            // â”€â”€â”€ APP BAR with Image Slider â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            SliverAppBar(
              expandedHeight: 320,
              pinned: true,
              floating: false,
              backgroundColor: const Color(0xFF394965),
              leading: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              // âœ… NO favourite/share buttons â€” removed as requested
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  children: [
                    // Main Image
                    if (propertyImages.isNotEmpty)
                      CachedNetworkImage(
                        imageUrl: propertyImages[currentImageIndex],
                        width: double.infinity,
                        height: 320,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFC5CAE9), Color(0xFF9FA8DA)],
                            ),
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFFC5CAE9), Color(0xFF9FA8DA)],
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.home_rounded,
                              size: 60,
                              color: Colors.white54,
                            ),
                          ),
                        ),
                      ),

                    // Gradient overlay at bottom
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 100,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              AppColors.primary.withOpacity(0.7),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Image counter badge
                    if (propertyImages.length > 1)
                      Positioned(
                        bottom: 16,
                        left: 20,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.45),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.photo_library_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${currentImageIndex + 1} / ${propertyImages.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Dot indicators
                    if (propertyImages.length > 1)
                      Positioned(
                        bottom: 20,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            propertyImages.length,
                            (index) => AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: currentImageIndex == index ? 20 : 7,
                              height: 7,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: currentImageIndex == index
                                    ? Colors.white
                                    : Colors.white.withOpacity(0.4),
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Left / Right tap zones
                    if (propertyImages.length > 1)
                      Positioned.fill(
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    currentImageIndex = currentImageIndex > 0
                                        ? currentImageIndex - 1
                                        : propertyImages.length - 1;
                                  });
                                },
                                child: Container(color: Colors.transparent),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    currentImageIndex =
                                        currentImageIndex <
                                            propertyImages.length - 1
                                        ? currentImageIndex + 1
                                        : 0;
                                  });
                                },
                                child: Container(color: Colors.transparent),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // â”€â”€â”€ THUMBNAIL STRIP â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            if (otherImages.isNotEmpty)
              SliverToBoxAdapter(
                child: Container(
                  height: 80,
                  color: AppColors.bgPage,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: otherImages.length,
                    itemBuilder: (context, index) {
                      final isSelected = currentImageIndex == index + 1;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => currentImageIndex = index + 1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 60,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.accent
                                  : AppColors.divider,
                              width: isSelected ? 2.5 : 1.5,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.accent.withOpacity(0.3),
                                      blurRadius: 8,
                                    ),
                                  ]
                                : [],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: CachedNetworkImage(
                              imageUrl: otherImages[index]['url'],
                              fit: BoxFit.cover,
                              placeholder: (context, url) =>
                                  Container(color: AppColors.accentLight),
                              errorWidget: (context, url, error) => const Icon(
                                Icons.broken_image_rounded,
                                color: AppColors.highlight,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

            // â”€â”€â”€ MAIN CONTENT â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isRented) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.lock_rounded, color: AppColors.danger),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Rented Out: This property is occupied and currently not available for new applications.',
                                style: TextStyle(
                                  color: AppColors.danger,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    // â”€â”€ Title + Price â”€â”€
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            propertyData['title']?.toString() ??
                                'Property Title',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: AppColors.appBarGradient,
                            borderRadius: BorderRadius.circular(50),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accent.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            price,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // â”€â”€ Type + ID â”€â”€
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.apartment_rounded,
                                size: 13,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                propertyData['property_type']
                                        ?.toString()
                                        .toUpperCase() ??
                                    '',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Builder(
                          builder: (context) {
                            final stat = propertyData["status"]?.toString().toLowerCase() ?? "";
                            final isRented = stat == "rented" || stat == "occupied";
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isRented
                                    ? Colors.red.withOpacity(0.15)
                                    : const Color(0xFF394965).withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isRented
                                      ? Colors.red.withOpacity(0.4)
                                      : const Color(0xFF394965).withOpacity(0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isRented ? Colors.red : const Color(0xFF394965),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isRented ? "Rented" : "Available",
                                    style: TextStyle(
                                      color: isRented ? const Color(0xFFF15A4A) : const Color(0xFF394965),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // â”€â”€ Location â”€â”€
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          size: 16,
                          color: AppColors.danger.withOpacity(0.85),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${propertyData['address']?.toString() ?? ''}, '
                            '${propertyData['city']?.toString() ?? ''}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // â”€â”€ Stats Row â”€â”€
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 20,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bgCard,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.07),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatCard(
                            icon: Icons.meeting_room_rounded,
                            value: propertyData['rooms']?.toString() ?? '0',
                            label: 'Rooms',
                            color: AppColors.accent,
                            bgColor: AppColors.accentLight,
                          ),
                          Container(
                            width: 1,
                            height: 50,
                            color: AppColors.divider,
                          ),
                          _buildStatCard(
                            icon: Icons.square_foot_rounded,
                            value: propertyData['area_sqft']?.toString() ?? '0',
                            label: 'Area (sqft)',
                            color: AppColors.success,
                            bgColor: const Color(0xFFF6FFED),
                          ),
                          Container(
                            width: 1,
                            height: 50,
                            color: AppColors.divider,
                          ),
                          _buildStatCard(
                            icon: Icons.bathtub_rounded,
                            value: propertyData['bathrooms']?.toString() ?? '0',
                            label: 'Bathrooms',
                            color: AppColors.warning,
                            bgColor: const Color(0xFFFFF7E6),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // â”€â”€ Description â”€â”€
                    _buildSectionTitle(
                      'Description',
                      Icons.description_outlined,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.bgCard,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        propertyData['description']?.toString() ??
                            'No description available.',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.7,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // â”€â”€ Amenities â”€â”€
                    _buildSectionTitle(
                      'Amenities',
                      Icons.check_circle_outline_rounded,
                    ),
                    const SizedBox(height: 12),
                    _buildAmenitiesSection(),

                    const SizedBox(height: 24),

                    // â”€â”€ Map â”€â”€
                    if (propertyLocation != null) _buildMapSection(),

                    const SizedBox(height: 20),

                    // â”€â”€ Images count â”€â”€
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.photo_library_rounded,
                            color: AppColors.accent,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${propertyImages.length} images available',
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.10),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () async {
                    if (isRented) {
                      _showAlreadyRentedDialog();
                      return;
                    }
                    if (widget.isGuest) {
                      _showGuestLoginDialog();
                      return;
                    }
                    if (renterId.isEmpty) {
                      await _getRenterId();
                      if (renterId.isEmpty) {
                        _showModernSnackBar(
                          'Please login to apply for rent',
                          AppColors.warning,
                        );
                        return;
                      }
                    }

                    // Block owner from applying for their own property
                    final String? ownerId = propertyData['owner_id']?.toString();
                    final isOwner = ownerId != null && renterId.isNotEmpty && ownerId == renterId;
                    if (isOwner) {
                      _showModernSnackBar(
                        'You cannot apply for your own property.',
                        AppColors.danger,
                      );
                      return;
                    }

                    // Allow re-apply only if previously rejected (and NOT rented/owner)
                    final bool isRejected = applicationStatus == 'rejected';
                    if (hasApplied && !isRejected) {
                      return; // Pending or approved — cannot re-apply
                    }

                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ApplyForRentScreen(
                          propertyId: widget.propertyId,
                          propertyTitle:
                              propertyData['title']?.toString() ?? 'Property',
                          propertyPrice: rentAmount,
                          baseUrl: widget.baseUrl,
                          renterId: renterId,
                        ),
                      ),
                    );
                    if (result == true) {
                      _showModernSnackBar(
                        applicationStatus == 'rejected'
                            ? 'Re-applied successfully! Awaiting review.'
                            : 'Application submitted successfully!',
                        AppColors.success,
                      );
                      // Clear cache and refresh status in place
                      await _clearPropertyDetailCache();
                      fetchPropertyDetails();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: () {
                      final String? oid = propertyData['owner_id']?.toString();
                      final bool isOwnerBtn = oid != null && renterId.isNotEmpty && oid == renterId;
                      if (isRented || isOwnerBtn) return Colors.grey[500];
                      if (applicationStatus == 'rejected') return const Color(0xFFF15A4A); // Coral
                      if (hasApplied) return Colors.grey[600];
                      return AppColors.primary;
                    }(),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: () {
                      final String? oid = propertyData['owner_id']?.toString();
                      final bool isOwnerBtn = oid != null && renterId.isNotEmpty && oid == renterId;
                      if (isRented || isOwnerBtn) return 2.0;
                      if (applicationStatus == 'rejected') return 8.0;
                      if (hasApplied) return 2.0;
                      return 8.0;
                    }(),
                    shadowColor: applicationStatus == 'rejected'
                        ? const Color(0xFFF15A4A).withOpacity(0.4)
                        : AppColors.primary.withOpacity(0.4),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Builder(builder: (context) {
                        final String? oid = propertyData['owner_id']?.toString();
                        final bool isOwnerBtn = oid != null && renterId.isNotEmpty && oid == renterId;
                        IconData icon;
                        String label;
                        if (isRented) {
                          icon = Icons.lock_rounded;
                          label = 'Already Rented';
                        } else if (isOwnerBtn) {
                          icon = Icons.admin_panel_settings_rounded;
                          label = 'Your Property (Owner)';
                        } else if (applicationStatus == 'rejected') {
                          icon = Icons.refresh_rounded;
                          label = 'Re-Apply';
                        } else if (hasApplied) {
                          icon = applicationStatus == 'approved'
                              ? Icons.verified_rounded
                              : Icons.fact_check_rounded;
                          label = applicationStatus == 'approved'
                              ? 'Application Approved'
                              : 'Already Applied';
                        } else {
                          icon = Icons.assignment_turned_in_rounded;
                          label = 'Apply for Rent';
                        }
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, color: Colors.white),
                            const SizedBox(width: 10),
                            Text(label,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              )
                            ),
                          ],
                        );
                      }),
                    ],   // closes children: [ of outer Row
                  ),     // closes Row(
                ),       // closes child: of ElevatedButton
              ),         // closes SizedBox
              if (propertyData['manager_id'] != null && 
                  propertyData['manager_id'].toString().isNotEmpty && 
                  propertyData['manager_id'].toString() != '0' &&
                  propertyData['manager_id'].toString() != 'null') ...[
                const SizedBox(height: 10),
                // âœ… CHAT WITH MANAGER BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () {
                      if (widget.isGuest) {
                        _showGuestLoginDialog();
                        return;
                      }
                      final managerId = propertyData['manager_id']?.toString() ?? '';
                      if (managerId.isEmpty) {
                        _showModernSnackBar("No contact info available for this property.", Colors.orange);
                        return;
                      }
                      if (renterId.isNotEmpty && managerId == renterId) {
                        _showModernSnackBar("You cannot chat with yourself.", AppColors.danger);
                        return;
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RenterChatDetailScreen(
                            managerId: managerId,
                            managerName: "Property Manager",
                            renterId: renterId,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: (renterId.isNotEmpty && propertyData['manager_id']?.toString() == renterId)
                          ? Colors.grey[600]
                          : AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 8,
                      shadowColor: AppColors.primary.withOpacity(0.4),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white),
                        const SizedBox(width: 10),
                        Text(
                          (renterId.isNotEmpty && propertyData['manager_id']?.toString() == renterId)
                              ? 'Your Property (Manager)'
                              : 'Chat with Manager',
                          style: const TextStyle(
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
            ],
          ),
        ),
      ),
    );
  }

  // â”€â”€â”€ SECTION TITLE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.accentLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppColors.accent),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  // â”€â”€â”€ STAT CARD â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required Color bgColor,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  // â”€â”€â”€ AMENITIES â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildAmenitiesSection() {
    if (amenitiesList.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: const Center(
          child: Text(
            'No amenities listed',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: amenitiesList.map((amenity) {
        String amenityName = amenity['name']?.toString() ?? 'Amenity';
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.accentLight,
            borderRadius: BorderRadius.circular(50),
            border: Border.all(color: AppColors.highlight.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 14,
                color: AppColors.accent,
              ),
              const SizedBox(width: 5),
              Text(
                amenityName,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // â”€â”€â”€ MAP SECTION â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildMapSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionTitle('Location', Icons.map_rounded),
            GestureDetector(
              onTap: _openInMaps,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.directions_rounded,
                      size: 14,
                      color: AppColors.accent,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Get Directions',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 210,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.10),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                FlutterMap(
                  mapController: mapController,
                  options: MapOptions(
                    center: propertyLocation,
                    zoom: 15,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                      subdomains: ['a', 'b', 'c', 'd'],
                      userAgentPackageName: 'com.example.app',
                      fallbackUrl:
                          'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: propertyLocation!,
                          width: 44,
                          height: 44,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.danger,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.danger.withOpacity(0.4),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.home_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Tap overlay
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(onTap: _showFullScreenMap),
                  ),
                ),
                // Tap hint
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.touch_app_rounded,
                          size: 12,
                          color: AppColors.accent,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Tap to expand',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(
              Icons.location_on_rounded,
              size: 14,
              color: AppColors.danger.withOpacity(0.8),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                '${propertyData['address']?.toString() ?? ''}, '
                '${propertyData['city']?.toString() ?? ''}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // â”€â”€â”€ FULL SCREEN MAP â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  void _showFullScreenMap() {
    if (propertyLocation == null) return;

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
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    color: AppColors.danger,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Property Location',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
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
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(0),
                ),
                child: FlutterMap(
                  options: MapOptions(
                    center: propertyLocation,
                    zoom: 15,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                      subdomains: ['a', 'b', 'c', 'd'],
                      userAgentPackageName: 'com.example.app',
                      fallbackUrl:
                          'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: propertyLocation!,
                          width: 50,
                          height: 50,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.danger,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.danger.withOpacity(0.4),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.home_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _openInMaps();
                      },
                      icon: const Icon(
                        Icons.directions_rounded,
                        color: AppColors.accent,
                      ),
                      label: const Text(
                        'Get Directions',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.accent),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _copyCoordinates();
                        Navigator.pop(context);
                      },
                      icon: const Icon(
                        Icons.copy_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: const Text(
                        'Copy Coords',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _copyCoordinates() {
    if (propertyLocation != null) {
      _showModernSnackBar(
        'ðŸ“ ${propertyLocation!.latitude}, ${propertyLocation!.longitude}',
        AppColors.accent,
      );
    }
  }
}

