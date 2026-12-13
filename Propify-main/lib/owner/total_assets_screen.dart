import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'package:propify/owner/owner_property_details_screen.dart';
import 'owner_app_bar_actions.dart';
import 'package:propify/api_constants.dart';
import 'owner_bottom_nav.dart';
import 'package:lottie/lottie.dart';
import 'package:propify/utils/app_event_bus.dart';
import '../providers/owner_providers.dart';

class TotalAssetsScreen extends ConsumerStatefulWidget {
  const TotalAssetsScreen({super.key});

  @override
  ConsumerState<TotalAssetsScreen> createState() =>
      _TotalAssetsScreenState();
}

class _TotalAssetsScreenState
    extends ConsumerState<TotalAssetsScreen> {
  Set favorites = {};
  TextEditingController searchController = TextEditingController();
  String searchQuery = "";
  String statusFilter = "All";
  String sortFilter = "None";

  final String baseImageUrl = "${ApiConstants.baseUrl}";

  StreamSubscription? _eventSubscription;

  @override
  void initState() {
    super.initState();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ownerPropertiesProvider.notifier).fetchProperties();
    });
    
    _eventSubscription = AppEventBus().stream.listen((event) {
      if (mounted) ref.read(ownerPropertiesProvider.notifier).fetchProperties();
    });
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    super.dispose();
  }

  // fetchProperties is now handled by ownerPropertiesProvider


  // Filtering is now done inside propertyScreen() using provider state


  void onSearchChanged(String value) {
    setState(() {
      searchQuery = value.toLowerCase();
    });
  }

  void applyFilter(String value) {
    setState(() {
      if (value == "Low" || value == "High") {
        sortFilter = value;
      } else {
        statusFilter = value;
      }
    });
  }


  Widget propertyCard(property) {
    String rawImage =
        property["image"]?.toString() ?? "";
    String imageUrl = rawImage.startsWith("http")
        ? rawImage
        : baseImageUrl + rawImage;

    bool isFav =
        favorites.contains(property["id"]);

    return GestureDetector(
      onTap: () {
        debugPrint("TAPPED ID: ${property["id"]}");

        /// IMAGE BHI PASS KARO
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                PropertyDetailsScreen(
              propertyId:
                  property["id"].toString(),
              passedImageUrl: imageUrl,
            ),
          ),
        );
      },
      child: Container(
        margin:
            const EdgeInsets.only(bottom: 15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.circular(15),
          boxShadow: const [
            BoxShadow(
                color: Colors.black12,
                blurRadius: 6)
          ],
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [

            /// IMAGE STACK
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(
                          top: Radius.circular(15)),
                  child: Image.network(
                    imageUrl,
                    height: 170,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder:
                        (_, __, ___) => Container(
                      height: 170,
                      color: Colors.grey[200],
                      child: const Icon(
                          Icons.home,
                          size: 60,
                          color: Colors.grey),
                    ),
                    loadingBuilder: (context,
                        child, loadingProgress) {
                      if (loadingProgress == null)
                        return child;
                      return Container(
                        height: 170,
                        color: Colors.grey[200],
                        child: const Center(
                            child:
                                CircularProgressIndicator(color: Color(0xFF394965))),
                      );
                    },
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: (property["status"]?.toString().toLowerCase() == "rented" || property["status"]?.toString().toLowerCase() == "occupied")
                          ? Colors.red.withOpacity(0.9)
                          : Colors.green.withOpacity(0.9),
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
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          (property["status"]?.toString().toLowerCase() == "rented" || property["status"]?.toString().toLowerCase() == "occupied")
                              ? "Rented"
                              : "Available",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: IconButton(
                    icon: Icon(
                      Icons.favorite,
                      color: isFav
                          ? Colors.red
                          : Colors.white,
                    ),
                    onPressed: () async {
                      setState(() {
                        if (isFav) {
                          favorites.remove(property["id"]);
                        } else {
                          favorites.add(property["id"]);
                        }
                      });
                      
                      // Save to global SharedPreferences
                      SharedPreferences prefs = await SharedPreferences.getInstance();
                      String favStr = prefs.getString('favourites') ?? '[]';
                      List<dynamic> globalFavs = [];
                      try {
                        globalFavs = json.decode(favStr);
                      } catch(e) {}
                      
                      if (isFav) {
                        // Removing
                        globalFavs.removeWhere((fav) => fav['id'] == property['id']);
                      } else {
                        // Adding
                        Map<String, dynamic> propToSave = Map<String, dynamic>.from(property);
                        propToSave['favorited_role'] = 'Owner';
                        globalFavs.add(propToSave);
                      }
                      await prefs.setString('favourites', json.encode(globalFavs));
                    },
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    property["title"] ?? "",
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight:
                            FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    property["description"] ?? "",
                    style: const TextStyle(
                        color: Colors.grey),
                    maxLines: 2,
                    overflow:
                        TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Rs ${property["rent_amount"]}",
                    style: const TextStyle(
                        fontWeight:
                            FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget propertyScreen() {
    final state = ref.watch(ownerPropertiesProvider);
    final properties = state.properties;

    List filteredProps = properties;
    if (statusFilter == "Available") {
      filteredProps = properties.where((p) => p["status"]?.toString().toLowerCase() == "available").toList();
    } else if (statusFilter == "Rented") {
      filteredProps = properties.where((p) {
        final stat = p["status"]?.toString().toLowerCase() ?? "";
        return stat == "rented" || stat == "occupied";
      }).toList();
    }
    if (searchQuery.isNotEmpty) {
      filteredProps = filteredProps.where((p) {
        final title = (p["title"] ?? "").toString().toLowerCase();
        final desc = (p["description"] ?? "").toString().toLowerCase();
        return title.contains(searchQuery) || desc.contains(searchQuery);
      }).toList();
    }
    if (sortFilter == "Low") {
      filteredProps.sort((a, b) => double.parse(a["rent_amount"].toString()).compareTo(double.parse(b["rent_amount"].toString())));
    } else if (sortFilter == "High") {
      filteredProps.sort((a, b) => double.parse(b["rent_amount"].toString()).compareTo(double.parse(a["rent_amount"].toString())));
    }

    if (state.isLoading && properties.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF394965)));
    }
    if (state.error.isNotEmpty && properties.isEmpty) {
      return Center(child: Text(state.error, style: const TextStyle(color: Color(0xFF394965))));
    }
    if (filteredProps.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset('assets/Home.json', width: 120, height: 120, repeat: false),
            const SizedBox(height: 16),
            const Text(
              "No properties found",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF7A8899),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(50),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF394965).withOpacity(0.10),
                  spreadRadius: 0,
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              style: const TextStyle(
                color: Color(0xFF212E43),
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: "Search properties...",
                hintStyle: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF394965),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(50),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(50),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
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
        Row(
          children: [
            const Spacer(),
            PopupMenuButton<String>(
              icon: const Icon(Icons.filter_list),
              onSelected: applyFilter,
              itemBuilder: (context) => [
                const PopupMenuItem(
                    value: "Available",
                    child: Text("Available")),
                const PopupMenuItem(
                    value: "Rented",
                    child: Text("Rented")),
                const PopupMenuItem(
                    value: "Low",
                    child: Text("Price Low â†’ High")),
                const PopupMenuItem(
                    value: "High",
                    child:
                        Text("Price High â†’ Low")),
              ],
            ),
          ],
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.read(ownerPropertiesProvider.notifier).fetchProperties(),
            color: const Color(0xFF212E43),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: filteredProps.length,
              itemBuilder: (context, index) {
                return propertyCard(
                    filteredProps[index]);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget searchScreen() {
    return const Center(
        child: Text("Search Screen"));
  }

  Widget settingsScreen() {
    return const Center(
        child: Text("Settings Screen"));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildOwnerAppBar(context, "My Properties"),
      body: propertyScreen(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const OwnerFloatingActionButton(),
      bottomNavigationBar: const OwnerBottomNavBar(currentIndex: 0),
    );
  }
}


