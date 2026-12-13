import 'dart:io';
import 'dart:typed_data';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:propify/api_constants.dart';
import 'owner_app_bar_actions.dart';
import 'package:propify/utils/api_cache_helper.dart';
import 'package:propify/utils/app_event_bus.dart';

class AddPropertyScreen extends StatefulWidget {
  const AddPropertyScreen({super.key});

  @override
  State<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends State<AddPropertyScreen> {
  String ownerId = "";

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final rentController = TextEditingController();
  final depositController = TextEditingController();
  final roomsController = TextEditingController();
  final bathroomsController = TextEditingController();
  final areaController = TextEditingController();
  final cityController = TextEditingController();
  final addressController = TextEditingController();
  final latController = TextEditingController();
  final lngController = TextEditingController();
  final searchController = TextEditingController();

  List<XFile> imageFiles = [];
  List<Uint8List> webImages = [];

  bool loading = false;
  String propertyType = "apartment";

  List amenities = [];
  List<String> selectedAmenities = [];

  LatLng selectedLocation = const LatLng(31.5204, 74.3587);
  final MapController mapController = MapController();
  bool _mapReady = false;

  // Search suggestions list
  List<Map<String, dynamic>> _searchSuggestions = [];
  bool _searchingLocation = false;
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    getOwnerId();
    fetchAmenities();
    searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _removeOverlay();
    searchController.removeListener(_onSearchChanged);
    searchController.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _showOverlay() {
    _removeOverlay();
    if (_searchSuggestions.isEmpty) return;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: 0,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 56),
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              constraints: const BoxConstraints(maxHeight: 220),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: ListView.separated(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: _searchSuggestions.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: Colors.grey.shade200),
                itemBuilder: (context, index) {
                  final item = _searchSuggestions[index];
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.location_on,
                        color: Colors.orange, size: 20),
                    title: Text(
                      item["display_name"] ?? "",
                      style: const TextStyle(fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _selectSuggestion(item),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  Future<void> _onSearchChanged() async {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 600), () async {
      final query = searchController.text.trim();

      if (query.length < 3) {
        if (mounted) {
          setState(() => _searchSuggestions = []);
          _removeOverlay();
        }
        return;
      }

      if (mounted) {
        setState(() => _searchingLocation = true);
      }

      try {
        var response = await Dio().get(
          "https://nominatim.openstreetmap.org/search",
          queryParameters: {
            "q": query,
            "format": "json",
            "limit": "7",
            "addressdetails": "1",
            "countrycodes": "pk",
          },
          options: Options(headers: {
            "User-Agent":
                "ManageMyProperty/1.0 (contact@managemyproperty.site)",
            "Accept-Language": "en",
          }),
        );

        if (response.statusCode == 200 &&
            response.data != null &&
            mounted) {
          setState(() {
            _searchSuggestions = List<Map<String, dynamic>>.from(
                response.data);
            _searchingLocation = false;
          });
          _showOverlay();
        }
      } catch (e) {
        if (mounted) setState(() => _searchingLocation = false);
      }
    });
  }

  void _selectSuggestion(Map<String, dynamic> result) {
    double lat = double.parse(result["lat"]);
    double lon = double.parse(result["lon"]);
    LatLng newLocation = LatLng(lat, lon);

    String fullAddress = _buildAddress(result);
    final addr = result["address"] ?? {};

    setState(() {
      selectedLocation = newLocation;
      latController.text = lat.toStringAsFixed(7);
      lngController.text = lon.toStringAsFixed(7);
      addressController.text = fullAddress;
      searchController.text = "";
      _searchSuggestions = [];

      if (cityController.text.isEmpty) {
        cityController.text = addr["city"] ??
            addr["town"] ??
            addr["state_district"] ??
            addr["state"] ??
            "";
      }
    });

    _removeOverlay();

    if (_mapReady) {
      mapController.move(newLocation, 16);
    }
  }

  // â”€â”€ Address parts se full address string banao â”€â”€
  String _buildAddress(Map result) {
    final addr = result["address"] ?? {};
    final parts = <String>[];

    if (addr["house_number"] != null) parts.add(addr["house_number"]);

    if (addr["road"] != null) {
      parts.add(addr["road"]);
    } else if (addr["pedestrian"] != null) {
      parts.add(addr["pedestrian"]);
    } else if (addr["street"] != null) {
      parts.add(addr["street"]);
    }

    if (addr["neighbourhood"] != null) {
      parts.add(addr["neighbourhood"]);
    } else if (addr["suburb"] != null) {
      parts.add(addr["suburb"]);
    }

    final city = addr["city"] ?? addr["town"] ?? addr["village"] ?? "";
    if (city.isNotEmpty && !parts.contains(city)) parts.add(city);

    if (parts.isEmpty) {
      return result["display_name"] ?? "";
    }

    return parts.join(", ");
  }

  // â”€â”€ Map tap: reverse geocoding se specific address nikalo â”€â”€
  Future<void> _onMapTap(TapPosition tapPosition, LatLng point) async {
    // Pehle marker move karo aur map bhi us point pe center karo
    setState(() {
      selectedLocation = point;
      latController.text = point.latitude.toStringAsFixed(7);
      lngController.text = point.longitude.toStringAsFixed(7);
    });

    if (_mapReady) {
      mapController.move(point, mapController.camera.zoom);
    }

    try {
      var response = await Dio().get(
        "https://nominatim.openstreetmap.org/reverse",
        queryParameters: {
          "lat": point.latitude.toString(),
          "lon": point.longitude.toString(),
          "format": "json",
          "addressdetails": "1",
          "zoom": "18", // max detail â€” street + house level
        },
        options: Options(headers: {
          "User-Agent":
              "ManageMyProperty/1.0 (contact@managemyproperty.site)",
          "Accept-Language": "en",
        }),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        final addr = data["address"] ?? {};

        // Specific address banao â€” house number se le ke city tak
        final parts = <String>[];

        if (addr["house_number"] != null)
          parts.add(addr["house_number"]);
        if (addr["road"] != null)
          parts.add(addr["road"]);
        else if (addr["pedestrian"] != null)
          parts.add(addr["pedestrian"]);
        else if (addr["path"] != null)
          parts.add(addr["path"]);

        if (addr["neighbourhood"] != null)
          parts.add(addr["neighbourhood"]);
        else if (addr["suburb"] != null)
          parts.add(addr["suburb"]);
        else if (addr["quarter"] != null)
          parts.add(addr["quarter"]);

        if (addr["city_district"] != null)
          parts.add(addr["city_district"]);

        final city =
            addr["city"] ?? addr["town"] ?? addr["village"] ?? "";
        if (city.isNotEmpty && !parts.contains(city))
          parts.add(city);

        final fullAddress = parts.isNotEmpty
            ? parts.join(", ")
            : data["display_name"] ?? "";

        if (mounted) {
          setState(() {
            if (fullAddress.isNotEmpty) {
              addressController.text = fullAddress;
            }
            // City field update karo
            cityController.text = city.isNotEmpty
                ? city
                : addr["state_district"] ?? addr["state"] ?? "";
          });
        }
      }
    } catch (e) {
      debugPrint("Reverse geocode error: $e");
    }
  }

  Future<void> getOwnerId() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      ownerId = prefs.getString("user_id") ?? "";
    });
  }

  Future fetchAmenities() async {
    // Basic fallback list that will ALWAYS show if API fails or net is slow
    final List defaultAmenities = [
      {"id": 1, "name": "AC"},
      {"id": 2, "name": "Heater"},
      {"id": 3, "name": "Parking"},
      {"id": 4, "name": "Wifi"},
      {"id": 5, "name": "Gym"},
      {"id": 6, "name": "Pool"},
      {"id": 7, "name": "Elevator"},
      {"id": 8, "name": "Balcony"},
      {"id": 9, "name": "Furnished"},
      {"id": 10, "name": "Security"},
    ];

    try {
      var response = await Dio().get(
        "${ApiConstants.apiUrl}amenities",
        options: Options(sendTimeout: const Duration(seconds: 5), receiveTimeout: const Duration(seconds: 5)),
      );
      if (response.statusCode == 200 && response.data["data"] != null) {
        setState(() {
          amenities = response.data["data"];
        });
        return;
      }
    } catch (e) {
      debugPrint("Amenities error: $e");
    }

    // If API failed or timed out, use fallback
    if (mounted) {
      setState(() {
        amenities = defaultAmenities;
      });
    }
  }

  Future pickImages() async {
    final pickedFiles = await ImagePicker().pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      if (kIsWeb) {
        for (var file in pickedFiles) {
          webImages.add(await file.readAsBytes());
        }
      } else {
        imageFiles.addAll(pickedFiles);
      }
      setState(() {});
    }
  }

  void clearForm() {
    titleController.clear();
    descriptionController.clear();
    rentController.clear();
    depositController.clear();
    roomsController.clear();
    bathroomsController.clear();
    areaController.clear();
    cityController.clear();
    addressController.clear();
    latController.clear();
    lngController.clear();
    searchController.clear();
    setState(() {
      imageFiles.clear();
      webImages.clear();
      selectedAmenities.clear();
    });
  }

  Future submitProperty() async {
    if (ownerId.isEmpty) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      ownerId = prefs.getString("user_id") ?? "";
    }
    if (ownerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User session invalid. Please log in again.")),
      );
      return;
    }

    if (imageFiles.isEmpty && webImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select at least one image")),
      );
      return;
    }
    if (titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a property title")),
      );
      return;
    }
    if (rentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter rent amount")),
      );
      return;
    }

    // Auto-fill latitude/longitude if empty from map pin
    if (latController.text.isEmpty) {
      latController.text = selectedLocation.latitude.toStringAsFixed(7);
    }
    if (lngController.text.isEmpty) {
      lngController.text = selectedLocation.longitude.toStringAsFixed(7);
    }
    if (cityController.text.trim().isEmpty) {
      cityController.text = "Lahore";
    }
    if (addressController.text.trim().isEmpty) {
      addressController.text = "Property Location";
    }

    setState(() => loading = true);

    try {
      FormData formData = FormData();

      formData.fields.addAll([
        MapEntry("owner_id", ownerId),
        MapEntry("title", titleController.text.trim()),
        MapEntry("description", descriptionController.text.trim().isEmpty ? titleController.text.trim() : descriptionController.text.trim()),
        MapEntry("property_type", propertyType),
        MapEntry("rent_amount", rentController.text.trim()),
        MapEntry("security_deposit", depositController.text.trim().isEmpty ? "0" : depositController.text.trim()),
        MapEntry("rooms", roomsController.text.trim().isEmpty ? "1" : roomsController.text.trim()),
        MapEntry("bathrooms", bathroomsController.text.trim().isEmpty ? "1" : bathroomsController.text.trim()),
        MapEntry("area_sqft", areaController.text.trim().isEmpty ? "500" : areaController.text.trim()),
        MapEntry("city", cityController.text.trim()),
        MapEntry("address", addressController.text.trim()),
        MapEntry("latitude", latController.text.trim()),
        MapEntry("longitude", lngController.text.trim()),
      ]);

      for (var id in selectedAmenities) {
        formData.fields.add(MapEntry("amenity_id[]", id));
      }

      if (kIsWeb) {
        for (var img in webImages) {
          formData.files.add(MapEntry(
            "images[]",
            MultipartFile.fromBytes(img, filename: "property.jpg"),
          ));
        }
      } else {
        for (var file in imageFiles) {
          formData.files.add(MapEntry(
            "images[]",
            await MultipartFile.fromFile(file.path, filename: file.name),
          ));
        }
      }

      var response = await Dio().post(
        "${ApiConstants.apiUrl}create_owner_property",
        data: formData,
        options: Options(headers: {
          "Accept": "application/json",
          "Content-Type": "multipart/form-data",
        },
        sendTimeout: const Duration(minutes: 3),
        receiveTimeout: const Duration(minutes: 3),
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Property Added Successfully"),
            backgroundColor: Colors.green,
          ),
        );
        clearForm();
        
        await ApiCacheHelper.removeCache("owner_properties_$ownerId");
        await ApiCacheHelper.removeCache("owner_dashboard_$ownerId");
        AppEventBus().fire(AppEvent('refresh_owner_properties'));
        
        if (mounted) Navigator.pop(context);
      }
    } on DioException catch (e) {
      String msg = "Server Error";
      if (e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map) {
          if (data['errors'] != null) {
            if (data['errors'] is Map) {
              final errMap = data['errors'] as Map;
              msg = errMap.values.map((v) => v is List ? v.join(", ") : v.toString()).join(" | ");
            } else {
              msg = data['errors'].toString();
            }
          } else if (data['error'] != null && data['error'].toString().isNotEmpty) {
            msg = data['error'].toString();
          } else if (data['message'] != null && data['message'].toString().isNotEmpty) {
            msg = data['message'].toString();
          }
        } else {
          msg = data.toString();
        }
      } else if (e.message != null && e.message!.isNotEmpty) {
        msg = e.message!;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $msg"), backgroundColor: Colors.red),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red),
      );
    }

    setState(() => loading = false);
  }

  Widget inputField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: keyboardType == TextInputType.number 
              ? [FilteringTextInputFormatter.digitsOnly] 
              : null,
          maxLines: maxLines,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        const SizedBox(height: 15),
      ],
    );
  }

  int get imageCount => kIsWeb ? webImages.length : imageFiles.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildOwnerAppBar(context, "Add Property"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// PHOTOS
            const Text("PHOTOS",
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  GestureDetector(
                    onTap: pickImages,
                    child: Container(
                      width: 90,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        border:
                            Border.all(color: const Color(0xFF394965), width: 2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Icon(Icons.add,
                            color: Color(0xFF394965), size: 30),
                      ),
                    ),
                  ),
                  ...List.generate(imageCount, (index) {
                    return Stack(
                      children: [
                        Container(
                          width: 90,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: kIsWeb
                                ? Image.memory(
                                    webImages[index],
                                    fit: BoxFit.cover,
                                    width: 90,
                                    height: 100,
                                  )
                                : Image.file(
                                    File(imageFiles[index].path),
                                    fit: BoxFit.cover,
                                    width: 90,
                                    height: 100,
                                  ),
                          ),
                        ),
                        if (index == 0)
                          Positioned(
                            bottom: 4,
                            left: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF212E43),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                "Primary",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 0,
                          right: 8,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                if (kIsWeb) {
                                  webImages.removeAt(index);
                                } else {
                                  imageFiles.removeAt(index);
                                }
                              });
                            },
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close,
                                  color: Colors.white, size: 18),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),

            const SizedBox(height: 20),

            inputField("Title", titleController),
            inputField("Description", descriptionController,
                maxLines: 3),

            const Text("Property Type",
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: propertyType,
              decoration:
                  const InputDecoration(border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(
                    value: "apartment", child: Text("Apartment")),
                DropdownMenuItem(
                    value: "house", child: Text("House")),
                DropdownMenuItem(
                    value: "room", child: Text("Room")),
                DropdownMenuItem(
                    value: "office", child: Text("Office")),
                DropdownMenuItem(
                    value: "shop", child: Text("Shop")),
              ],
              onChanged: (value) {
                setState(() => propertyType = value!);
              },
            ),

            const SizedBox(height: 20),

            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(4),
              ),
              child: ExpansionTile(
                title: const Text("Select Amenities", style: TextStyle(fontWeight: FontWeight.w500)),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: amenities.map((amenity) {
                        String id = amenity["id"].toString();
                        String name = amenity["name"].toString();
                        bool isSelected = selectedAmenities.contains(id);
                        return FilterChip(
                          label: Text(name, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : Colors.black87)),
                          selected: isSelected,
                          selectedColor: const Color(0xFF394965),
                          checkmarkColor: Colors.white,
                          backgroundColor: Colors.grey.shade200,
                          onSelected: (checked) {
                            setState(() {
                              if (checked) {
                                selectedAmenities.add(id);
                              } else {
                                selectedAmenities.remove(id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            inputField("Rent Amount", rentController,
                keyboardType: TextInputType.number),
            inputField("Security Deposit", depositController,
                keyboardType: TextInputType.number),
            inputField("Rooms", roomsController,
                keyboardType: TextInputType.number),
            inputField("Bathrooms", bathroomsController,
                keyboardType: TextInputType.number),
            inputField("Area (sqft)", areaController,
                keyboardType: TextInputType.number),
            inputField("City", cityController),
            inputField("Address", addressController),

            const SizedBox(height: 10),

            // â”€â”€ SEARCH FIELD with live dropdown â”€â”€
            CompositedTransformTarget(
              link: _layerLink,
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
                  style: const TextStyle(
                    color: Color(0xFF212E43),
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: "Search location...",
                    hintStyle: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF394965),
                    ),
                    suffixIcon: _searchingLocation
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Color(0xFF394965)),
                            ),
                          )
                        : IconButton(
                            icon: const Icon(Icons.my_location_rounded,
                                color: Color(0xFF394965)),
                            onPressed: () {
                              if (_searchSuggestions.isNotEmpty) {
                                _selectSuggestion(_searchSuggestions[0]);
                              }
                            },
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

            const SizedBox(height: 12),

            // â”€â”€ MAP â”€â”€
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 250,
                child: FlutterMap(
                  mapController: mapController,
                  options: MapOptions(
                    initialCenter: selectedLocation,
                    initialZoom: 13,
                    onMapReady: () {
                      setState(() => _mapReady = true);
                    },
                    onTap: _onMapTap,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                      subdomains: const ['a', 'b', 'c'],
                      userAgentPackageName: "com.propify.app",
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: selectedLocation,
                          width: 50,
                          height: 50,
                          child: const Icon(Icons.location_pin,
                              color: Colors.red, size: 40),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 15),

            inputField("Latitude", latController,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true)),
            inputField("Longitude", lngController,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true)),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: loading ? null : submitProperty,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF212E43),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: loading
                    ? const CircularProgressIndicator(
                        color: Colors.white)
                    : const Text("Submit Property",
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}


