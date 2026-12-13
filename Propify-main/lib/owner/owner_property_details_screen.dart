import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'dart:convert';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'edit_property_screen.dart';
import 'assign_manager_screen.dart';
import '../manager/rent_collection_screen.dart';
import '../manager/maintenance_jobs_screen.dart';
import '../manager/financial_report_screen.dart';
import 'package:propify/api_constants.dart';
import 'owner_app_bar_actions.dart';
import '../utils/api_cache_helper.dart';

class PropertyDetailsScreen extends StatefulWidget {
  final String propertyId;
  final String? passedImageUrl;

  const PropertyDetailsScreen({
    super.key,
    required this.propertyId,
    this.passedImageUrl,
  });

  @override
  State<PropertyDetailsScreen> createState() =>
      _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState
    extends State<PropertyDetailsScreen> {
  Map<String, dynamic> propertyData = {};
  List<dynamic> amenitiesList = [];
  List<String> propertyImages = [];
  int currentImageIndex = 0;
  bool isLoading = true;
  bool isError = false;
  String errorMessage = '';

  final String baseUrl =
      "${ApiConstants.baseUrl}";

  @override
  void initState() {
    super.initState();
    if (widget.passedImageUrl != null &&
        widget.passedImageUrl!.isNotEmpty) {
      propertyImages.add(widget.passedImageUrl!);
    }
    fetchPropertyDetails();
  }

  Future<void> fetchPropertyDetails() async {
    if (propertyData.isEmpty) {
      setState(() {
        isLoading = true;
        isError = false;
      });
    }

    try {
      await ApiCacheHelper.fetchWithCache(
        cacheKey: "property_detail_${widget.propertyId}",
        apiUrl: "${baseUrl}api/renter_property_detail",
        isPost: true,
        data: {"property_id": widget.propertyId},
        onData: (data) async {
          if (!mounted) return;
          if (data["status"] == true) {
            var detailsData = data["data"];
            var propData = detailsData["property"] ?? detailsData;

            List<String> images = [];

            if (widget.passedImageUrl != null &&
                widget.passedImageUrl!.isNotEmpty) {
              images.add(widget.passedImageUrl!);
            }

            List<String> imageKeys = [
              'image', 'image_url', 'photo',
              'thumbnail', 'cover_image', 'img'
            ];

            for (String key in imageKeys) {
              String val =
                  propData[key]?.toString() ?? "";
              if (val.isNotEmpty && val != "null") {
                String fullUrl = val.startsWith("http")
                    ? val
                    : baseUrl + val;
                if (!images.contains(fullUrl)) {
                  images.add(fullUrl);
                }
              }
            }

            var imgList = detailsData["images"];
            if (imgList != null && imgList is List) {
              for (var img in imgList) {
                String imgUrl =
                    img["image_url"]?.toString() ??
                    img["image"]?.toString() ??
                    img["url"]?.toString() ??
                    "";
                if (imgUrl.isNotEmpty &&
                    imgUrl != "null") {
                  String fullUrl =
                      imgUrl.startsWith("http")
                          ? imgUrl
                          : baseUrl + imgUrl;
                  if (!images.contains(fullUrl)) {
                    images.add(fullUrl);
                  }
                }
              }
            }

            if (images.isEmpty) {
              images.add(
                  "https://placehold.co/800x400/EEEEEE/999999?text=No+Image");
            }

            // Ensure the map is mutable
            Map<String, dynamic> mutablePropData = Map<String, dynamic>.from(propData);

            // --- SMART CACHE: Read assigned manager locally if API is missing it ---
            try {
              SharedPreferences prefs = await SharedPreferences.getInstance();
              String cacheKey = "local_assigned_manager_${widget.propertyId}";
              String? localData = prefs.getString(cacheKey);
              if (localData != null) {
                Map<String, dynamic> parsed = jsonDecode(localData);
                if (mutablePropData["manager_name"] == null || mutablePropData["manager_name"].toString().isEmpty) {
                  mutablePropData["manager_name"] = parsed["manager_name"];
                  mutablePropData["manager_id"] = parsed["manager_id"];
                }
              }
            } catch (e) {
              debugPrint("Cache read error: $e");
            }

            setState(() {
              propertyData = mutablePropData;
              amenitiesList = detailsData["amenities"] ?? [];
              propertyImages = images;
              currentImageIndex = 0;
              isLoading = false;
              isError = false;
            });
          } else {
            if (propertyData.isEmpty) {
              setState(() {
                isError = true;
                errorMessage = data["message"] ?? "Failed to load";
                isLoading = false;
              });
            }
          }
        },
        onError: (err) {
          if (mounted && propertyData.isEmpty) {
            setState(() {
              isError = true;
              errorMessage = "Network error. Check internet.";
              isLoading = false;
            });
          }
        }
      );
    } catch (e) {
      debugPrint("ERROR: $e");
      if (mounted && propertyData.isEmpty) {
        setState(() {
          isError = true;
          errorMessage = "Network error. Check internet.";
          isLoading = false;
        });
      }
    }
  }

  Future<void> unlistProperty() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(
              color: Color(0xFF394965)),
        ),
      );

      var response = await Dio().post(
        "${baseUrl}api/update_property_status",
        data: {"property_id": widget.propertyId},
        options: Options(
          headers: {"Accept": "application/json"},
          contentType:
              "application/x-www-form-urlencoded",
        ),
      );

      debugPrint("UNLIST RESPONSE: ${response.data}");

      Navigator.pop(context);

      if (response.data["status"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                "Property unlisted successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response.data["message"] ??
                  "Failed to unlist property",
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context);
      debugPrint("UNLIST ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// ? SELF-MANAGE — Owner khud ko manager assign kare
  Future<void> selfManageProperty() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Self Manage Property?",
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text("Self Manage"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(color: Colors.blue),
        ),
      );

      SharedPreferences prefs = await SharedPreferences.getInstance();
      String ownerId = prefs.getString("user_id") ?? "";

      var response = await Dio().post(
        "${baseUrl}api/assign_manager",
        data: {
          "property_id": widget.propertyId,
          "manager_id": ownerId,
          "owner_id": ownerId,
        },
        options: Options(
          headers: {"Accept": "application/json"},
          contentType: "application/x-www-form-urlencoded",
        ),
      );

      Navigator.pop(context);

      if (response.data["status"] == true ||
          response.data["status"] == "success") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Self-management activated! ?"),
            backgroundColor: Colors.green,
          ),
        );
        fetchPropertyDetails();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response.data["message"] ?? "Failed to activate self-management",
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// ? Manager Tool Button Helper
  Widget _managerToolBtn(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  LatLng? get propertyLatLng {
    try {
      double lat = double.parse(
          propertyData["latitude"].toString());
      double lng = double.parse(
          propertyData["longitude"].toString());
      return LatLng(lat, lng);
    } catch (_) {
      return null;
    }
  }

  Widget _statCard(IconData icon, String value,
      String label, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600])),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {

    if (isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F9FA),
        appBar: buildOwnerAppBar(context, "Property Detail"),
        body: Column(
          children: [
            if (propertyImages.isNotEmpty)
              Image.network(
                propertyImages[0],
                width: double.infinity,
                height: 250,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Container(
                  height: 250,
                  color: Colors.grey[200],
                  child: Icon(Icons.home,
                      size: 80,
                      color: Colors.grey[400]),
                ),
              )
            else
              Container(
                height: 250,
                color: Colors.grey[200],
                child: Icon(Icons.home,
                    size: 80,
                    color: Colors.grey[400]),
              ),
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(
                    color: Color(0xFF394965)),
              ),
            ),
          ],
        ),
      );
    }

    if (isError) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F9FA),
        appBar: buildOwnerAppBar(context, "Property Detail"),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline,
                    size: 80, color: Colors.red[300]),
                const SizedBox(height: 20),
                const Text("Something went wrong",
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text(errorMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.grey[600])),
                const SizedBox(height: 30),
                ElevatedButton.icon(
                  onPressed: fetchPropertyDetails,
                  icon: const Icon(Icons.refresh),
                  label: const Text("Try Again"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF212E43),
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(
                            horizontal: 30,
                            vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final rentAmount = double.tryParse(
            propertyData["rent_amount"]
                    ?.toString() ??
                "0") ??
        0;
    final price = NumberFormat.currency(
            symbol: "Rs ", decimalDigits: 0)
        .format(rentAmount);

    String title =
        propertyData["title"]?.toString() ?? "";
    String address =
        propertyData["address"]?.toString() ?? "";
    String city =
        propertyData["city"]?.toString() ?? "";
    String rooms =
        propertyData["rooms"]?.toString() ?? "0";
    String baths =
        propertyData["bathrooms"]?.toString() ?? "0";
    String area =
        propertyData["area_sqft"]?.toString() ?? "0";
    String propType =
        propertyData["property_type"]
                ?.toString()
                .toUpperCase() ??
            "";
    String description =
        propertyData["description"]?.toString() ?? "";
    String deposit =
        propertyData["security_deposit"]
                ?.toString() ??
            "";
    String managerName =
        propertyData["manager_name"]?.toString() ?? "";
    String managerRating =
        propertyData["manager_rating"]?.toString() ??
            "";
    String managerStatus =
        propertyData["manager_status"]?.toString() ??
            "Active";

    LatLng? latLng = propertyLatLng;

    int safeIndex = propertyImages.isEmpty
        ? 0
        : currentImageIndex.clamp(
            0, propertyImages.length - 1);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildOwnerAppBar(context, "Property Detail"),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [

            Stack(
              children: [
                propertyImages.isNotEmpty
                    ? Image.network(
                        propertyImages[safeIndex],
                        width: double.infinity,
                        height: 250,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (_, error, __) => Container(
                          height: 250,
                          color: Colors.grey[200],
                          child: Icon(Icons.home,
                              size: 80,
                              color: Colors.grey[400]),
                        ),
                        loadingBuilder: (context,
                            child, loadingProgress) {
                          if (loadingProgress == null)
                            return child;
                          return Container(
                            height: 250,
                            color: Colors.grey[100],
                            child: const Center(
                                child:
                                    CircularProgressIndicator(
                              color: Color(0xFF394965),
                            )),
                          );
                        },
                      )
                    : Container(
                        height: 250,
                        color: Colors.grey[200],
                        child: Icon(Icons.home,
                            size: 80,
                            color: Colors.grey[400]),
                      ),

                if (propertyImages.length > 1)
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            currentImageIndex =
                                (currentImageIndex - 1)
                                    .clamp(
                                        0,
                                        propertyImages
                                                .length -
                                            1);
                          });
                        },
                        child: const CircleAvatar(
                          backgroundColor:
                              Colors.black38,
                          child: Icon(
                              Icons.arrow_back_ios,
                              color: Colors.white,
                              size: 16),
                        ),
                      ),
                    ),
                  ),

                if (propertyImages.length > 1)
                  Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            currentImageIndex =
                                (currentImageIndex + 1)
                                    .clamp(
                                        0,
                                        propertyImages
                                                .length -
                                            1);
                          });
                        },
                        child: const CircleAvatar(
                          backgroundColor:
                              Colors.black38,
                          child: Icon(
                              Icons.arrow_forward_ios,
                              color: Colors.white,
                              size: 16),
                        ),
                      ),
                    ),
                  ),

                if (propertyImages.length > 1)
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: List.generate(
                        propertyImages.length,
                        (i) => Container(
                          width: 8,
                          height: 8,
                          margin:
                              const EdgeInsets.symmetric(
                                  horizontal: 4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: safeIndex == i
                                ? Colors.white
                                : Colors.white
                                    .withOpacity(0.5),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [

                  Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(title,
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight:
                                    FontWeight.bold)),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding:
                            const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF394965),
                          borderRadius:
                              BorderRadius.circular(20),
                        ),
                        child: Text(price,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight:
                                    FontWeight.bold,
                                fontSize: 14)),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      if (propType.isNotEmpty) ...[
                        const Icon(Icons.apartment,
                            size: 16,
                            color: Color(0xFF394965)),
                        const SizedBox(width: 4),
                        Text(propType,
                            style: const TextStyle(
                                color: Color(0xFF394965),
                                fontWeight: FontWeight.w500,
                                fontSize: 13)),
                        const SizedBox(width: 12),
                      ],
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
                                  : Colors.green.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isRented
                                    ? Colors.red.withOpacity(0.4)
                                    : Colors.green.withOpacity(0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: isRented ? Colors.red : Colors.green,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isRented ? "Rented" : "Available",
                                  style: TextStyle(
                                    color: isRented ? Colors.red[700] : Colors.green[700],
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

                  const SizedBox(height: 6),

                  Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_on,
                          size: 16,
                          color: Colors.red[400]),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          [address, city]
                              .where((e) => e.isNotEmpty)
                              .join(", "),
                          style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius:
                          BorderRadius.circular(15),
                      border: Border.all(
                          color: Colors.grey[200]!),
                    ),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceAround,
                      children: [
                        _statCard(Icons.meeting_room,
                            rooms, "Rooms", Colors.blue),
                        _statCard(Icons.square_foot,
                            area, "Area (sqft)",
                            Colors.green),
                        _statCard(Icons.bathtub, baths,
                            "Bathrooms", Colors.orange),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  if (deposit.isNotEmpty &&
                      deposit != "0") ...[
                    Row(children: [
                      Icon(Icons.security,
                          size: 16,
                          color: Colors.grey[600]),
                      const SizedBox(width: 6),
                      Text(
                          "Security Deposit: Rs $deposit",
                          style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 13)),
                    ]),
                    const SizedBox(height: 16),
                  ],

                  if (description.isNotEmpty) ...[
                    const Text("Description",
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius:
                            BorderRadius.circular(15),
                        border: Border.all(
                            color: Colors.grey[200]!),
                      ),
                      child: Text(description,
                          style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                              height: 1.5)),
                    ),
                    const SizedBox(height: 20),
                  ],

                  const Text("Amenities",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  amenitiesList.isEmpty
                      ? Container(
                          padding:
                              const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius:
                                BorderRadius.circular(15),
                            border: Border.all(
                                color: Colors.grey[200]!),
                          ),
                          child: const Center(
                              child: Text(
                                  "No amenities listed",
                                  style: TextStyle(
                                      color:
                                          Colors.grey))),
                        )
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children:
                              amenitiesList.map((a) {
                            String name =
                                a["name"]?.toString() ??
                                a["amenity_name"]
                                    ?.toString() ??
                                "";
                            return Container(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                      horizontal: 12,
                                      vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.blue
                                    .withOpacity(0.1),
                                borderRadius:
                                    BorderRadius.circular(
                                        20),
                                border: Border.all(
                                    color: Colors.blue
                                        .withOpacity(
                                            0.3)),
                              ),
                              child: Row(
                                mainAxisSize:
                                    MainAxisSize.min,
                                children: [
                                  Icon(
                                      Icons.check_circle,
                                      size: 14,
                                      color:
                                          Colors.blue[700]),
                                  const SizedBox(width: 4),
                                  Text(name,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors
                                              .blue[700],
                                          fontWeight:
                                              FontWeight
                                                  .w500)),
                                ],
                              ),
                            );
                          }).toList(),
                        ),

                  const SizedBox(height: 20),

                  const Text("Location",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Container(
                    height: 220,
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(15),
                      border: Border.all(
                          color: Colors.grey[200]!),
                    ),
                    child: ClipRRect(
                      borderRadius:
                          BorderRadius.circular(15),
                      child: latLng != null
                          ? FlutterMap(
                              options: MapOptions(
                                initialCenter: latLng,
                                initialZoom: 15,
                                interactionOptions: const InteractionOptions(
                                  flags: InteractiveFlag.none,
                                ),
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate:
                                      "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                                  subdomains: const [
                                    'a', 'b', 'c'
                                  ],
                                  userAgentPackageName:
                                      "com.propify.app",
                                ),
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      point: latLng,
                                      width: 50,
                                      height: 50,
                                      child: const Icon(
                                        Icons.location_on,
                                        color: Colors.red,
                                        size: 40,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : Container(
                              color: Colors.grey[100],
                              child: Center(
                                child: Text(
                                  "Location not available",
                                  style: TextStyle(
                                      color:
                                          Colors.grey[500]),
                                ),
                              ),
                            ),
                    ),
                  ),

                  // ? MANAGER SECTION — with Self-Manage Tools
                  if (managerName.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text("Manager",
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius:
                            BorderRadius.circular(15),
                        border: Border.all(
                            color: Colors.grey[200]!),
                      ),
                      child: Column(
                        children: [
                          Row(children: [
                            CircleAvatar(
                              backgroundColor: const Color(0xFF394965)
                                  .withOpacity(0.2),
                              child: Text(
                                managerName[0].toUpperCase(),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF394965)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      "Manager: $managerName",
                                      style: const TextStyle(
                                          fontWeight:
                                              FontWeight.w600,
                                          fontSize: 14)),
                                  Text(
                                      managerName == propertyData["owner_name"]?.toString()
                                          ? "Self-Managed ?"
                                          : "Assigned · Rating $managerRating",
                                      style: TextStyle(
                                          color:
                                              Colors.grey[500],
                                          fontSize: 12)),
                                ],
                              ),
                            ),
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4),
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: managerName == propertyData["owner_name"]?.toString()
                                        ? const Color(0xFF394965)
                                        : Colors.green),
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: Text(
                                  managerName == propertyData["owner_name"]?.toString()
                                      ? "Self"
                                      : managerStatus,
                                  style: TextStyle(
                                      color: managerName == propertyData["owner_name"]?.toString()
                                          ? const Color(0xFF394965)
                                          : Colors.green,
                                      fontSize: 12,
                                      fontWeight:
                                          FontWeight.w500)),
                            ),
                          ]),

                          // ? MANAGER TOOLS — Quick Actions
                          if (managerName == propertyData["owner_name"]?.toString()) ...[
                            const SizedBox(height: 14),
                            const Divider(),
                            const SizedBox(height: 8),
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text("Manager Tools",
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _managerToolBtn(
                                  Icons.monetization_on_outlined,
                                  "Rent",
                                  Colors.green,
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          RentCollectionScreen(
                                        propertyId: widget.propertyId,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _managerToolBtn(
                                  Icons.build_outlined,
                                  "Maintenance",
                                  Colors.orange,
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const MaintenanceJobsScreen(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _managerToolBtn(
                                  Icons.bar_chart_outlined,
                                  "Reports",
                                  Colors.purple,
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const FinancialReportScreen(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final result =
                            await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                EditPropertyScreen(
                              propertyId:
                                  widget.propertyId,
                              propertyData: propertyData,
                            ),
                          ),
                        );
                        if (result == true) {
                          fetchPropertyDetails();
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                            color: Color(0xFF212E43)),
                        padding:
                            const EdgeInsets.symmetric(
                                vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(
                                    12)),
                      ),
                      child: const Text("Edit Property",
                          style: TextStyle(
                              color: Color(0xFF212E43),
                              fontWeight:
                                  FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder:
                              (BuildContext context) {
                            return AlertDialog(
                              title: const Text(
                                "Unlist Property",
                                style: TextStyle(
                                    fontWeight:
                                        FontWeight.bold),
                              ),
                              content: const Text(
                                "Are you sure you want to unlist this property? It will no longer be visible to renters.",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(
                                          context),
                                  child: const Text("No",
                                      style: TextStyle(
                                          color: Colors
                                              .grey)),
                                ),
                                ElevatedButton(
                                  onPressed: () async {
                                    Navigator.pop(
                                        context);
                                    await unlistProperty();
                                  },
                                  style: ElevatedButton
                                      .styleFrom(
                                    backgroundColor:
                                        Colors.red,
                                    foregroundColor:
                                        Colors.white,
                                  ),
                                  child: const Text(
                                      "Yes, Unlist"),
                                ),
                              ],
                            );
                          },
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(
                                vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(
                                    12)),
                      ),
                      child: const Text("Unlist Property",
                          style: TextStyle(
                              fontWeight:
                                  FontWeight.bold)),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // ? DUAL MODE — Self Manage + Assign Manager
              Row(
                children: [
                  // SELF MANAGE BUTTON
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: selfManageProperty,
                      icon: const Icon(Icons.person_outlined,
                          color: Colors.green, size: 18),
                      label: const Text("Self Manage",
                          style: TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.green),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  // ASSIGN MANAGER BUTTON
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                AssignManagerScreen(
                              propertyId: widget.propertyId,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.person_add_outlined,
                          color: Color(0xFF212E43), size: 18),
                      label: const Text("Assign Mgr",
                          style: TextStyle(
                              color: Color(0xFF212E43),
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF212E43)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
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
}


