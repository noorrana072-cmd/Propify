import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:propify/api_constants.dart';
import 'package:intl/intl.dart';
import 'package:propify/renter/property_detail_screen.dart' as renter_details;
import 'package:propify/owner/owner_property_details_screen.dart' as owner_details;

class UnifiedFavoritesScreen extends StatefulWidget {
  const UnifiedFavoritesScreen({super.key});

  @override
  State<UnifiedFavoritesScreen> createState() => _UnifiedFavoritesScreenState();
}

class _UnifiedFavoritesScreenState extends State<UnifiedFavoritesScreen> {
  List<dynamic> _favorites = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() => _loading = true);
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String favStr = prefs.getString('favourites') ?? '[]';
    try {
      final List<dynamic> loaded = json.decode(favStr);
      setState(() {
        _favorites = loaded;
      });
    } catch (e) {
      debugPrint("Error loading favorites: $e");
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _removeFavorite(Map<String, dynamic> property) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _favorites.removeWhere((fav) => fav['id'] == property['id']);
    });
    await prefs.setString('favourites', json.encode(_favorites));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Removed from favorites'), backgroundColor: Colors.red, duration: Duration(seconds: 1)),
      );
    }
  }

  String _formatPrice(dynamic rentAmount) {
    if (rentAmount == null) return 'Rs 0';
    String rentStr = rentAmount.toString().replaceAll(',', '').trim();
    try {
      if (rentAmount is num) return NumberFormat.currency(symbol: 'Rs ', decimalDigits: 0).format(rentAmount);
      double? rentDouble = double.tryParse(rentStr);
      if (rentDouble != null) return NumberFormat.currency(symbol: 'Rs ', decimalDigits: 0).format(rentDouble);
      int? rentInt = int.tryParse(rentStr);
      if (rentInt != null) return NumberFormat.currency(symbol: 'Rs ', decimalDigits: 0).format(rentInt);
    } catch (e) {}
    return 'Rs $rentAmount';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F9),
      appBar: AppBar(
        title: const Text("My Favorites", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2CA363)))
          : _favorites.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadFavorites,
                  color: const Color(0xFF2CA363),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _favorites.length,
                    itemBuilder: (context, index) {
                      final prop = _favorites[index];
                      final role = prop['favorited_role'] ?? 'Renter';
                      
                      String rawImage = prop["image"]?.toString() ?? prop["image_url"]?.toString() ?? "";
                      String imageUrl = rawImage.startsWith("http") ? rawImage : ApiConstants.baseUrl + rawImage;
                      
                      Color roleColor = role == 'Owner' ? const Color(0xFF6B8CA8) : const Color(0xFF2CA363);

                      return GestureDetector(
                        onTap: () {
                          // Depending on role, push to appropriate detail screen
                          if (role == 'Owner') {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => owner_details.PropertyDetailsScreen(propertyId: prop["id"].toString(), passedImageUrl: imageUrl)));
                          } else {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => renter_details.PropertyDetailScreen(propertyId: prop['id'].toString(), baseUrl: ApiConstants.baseUrl)));
                          }
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                    child: Image.network(
                                      imageUrl,
                                      height: 180,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(height: 180, color: Colors.grey.shade200, child: const Icon(Icons.home, size: 60, color: Colors.grey)),
                                    ),
                                  ),
                                  // Role Badge
                                  Positioned(
                                    left: 12,
                                    top: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: roleColor.withOpacity(0.9),
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(role == 'Owner' ? Icons.real_estate_agent : Icons.search, size: 12, color: Colors.white),
                                          const SizedBox(width: 6),
                                          Text(
                                            "Saved as $role",
                                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  // Favorite Button
                                  Positioned(
                                    right: 12,
                                    top: 12,
                                    child: GestureDetector(
                                      onTap: () => _removeFavorite(prop),
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)]),
                                        child: const Icon(Icons.favorite, color: Colors.red, size: 20),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      prop['title'] ?? 'Unknown Property',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(Icons.location_on, size: 14, color: Colors.grey.shade600),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            prop['address'] ?? prop['description'] ?? 'No address',
                                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _formatPrice(prop['rent_amount'] ?? prop['price']),
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: roleColor),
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
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            "No Favorites Yet",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 8),
          Text(
            "Properties you save will appear here.",
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
