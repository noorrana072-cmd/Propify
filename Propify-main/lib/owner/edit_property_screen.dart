import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:propify/api_constants.dart';
import 'owner_app_bar_actions.dart';
import 'package:propify/utils/api_cache_helper.dart';
import 'package:propify/utils/app_event_bus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EditPropertyScreen extends StatefulWidget {
  final String propertyId;
  final Map<String, dynamic> propertyData;

  const EditPropertyScreen({
    super.key,
    required this.propertyId,
    required this.propertyData,
  });

  @override
  State<EditPropertyScreen> createState() =>
      _EditPropertyScreenState();
}

class _EditPropertyScreenState
    extends State<EditPropertyScreen> {
  final titleController = TextEditingController();
  final descController = TextEditingController();
  final rentController = TextEditingController();
  final depositController = TextEditingController();

  String selectedType = "apartment";
  bool loading = false;

  XFile? newImage;
  Uint8List? webImage;

  final String baseUrl =
      "${ApiConstants.baseUrl}";

  @override
  void initState() {
    super.initState();
    titleController.text =
        widget.propertyData["title"]?.toString() ?? "";
    descController.text =
        widget.propertyData["description"]?.toString() ?? "";
    rentController.text =
        widget.propertyData["rent_amount"]?.toString() ?? "";
    depositController.text =
        widget.propertyData["security_deposit"]?.toString() ?? "";

    String type =
        widget.propertyData["property_type"]
                ?.toString()
                .toLowerCase() ??
            "apartment";
    if (["apartment", "house", "office", "shop"]
        .contains(type)) {
      selectedType = type;
    }
  }

  Future<void> pickImage() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery);
    if (picked != null) {
      if (kIsWeb) {
        webImage = await picked.readAsBytes();
      } else {
        newImage = picked;
      }
      setState(() {});
    }
  }

  Future<void> saveChanges() async {
    if (titleController.text.isEmpty ||
        descController.text.isEmpty ||
        rentController.text.isEmpty ||
        depositController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Please fill all fields")),
      );
      return;
    }

    setState(() {
      loading = true;
    });

    try {
      FormData formData = FormData();

      formData.fields.addAll([
        MapEntry("property_id", widget.propertyId),
        MapEntry("title", titleController.text.trim()),
        MapEntry("description", descController.text.trim()),
        MapEntry("property_type", selectedType),
        MapEntry("rent_amount", rentController.text.trim()),
        MapEntry("security_deposit", depositController.text.trim()),
      ]);

      if (!kIsWeb && newImage != null) {
        formData.files.add(MapEntry(
          "image",
          await MultipartFile.fromFile(
            newImage!.path,
            filename: "property.jpg",
          ),
        ));
      } else if (kIsWeb && webImage != null) {
        formData.files.add(MapEntry(
          "image",
          MultipartFile.fromBytes(webImage!,
              filename: "property.jpg"),
        ));
      }

      var response = await Dio().post(
        "${baseUrl}api/update_property",
        data: formData,
        options: Options(
          headers: {"Accept": "application/json"},
          sendTimeout: const Duration(minutes: 3),
          receiveTimeout: const Duration(minutes: 3),
        ),
      );

      debugPrint("UPDATE RESPONSE: ${response.data}");

      if (response.data["status"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Property updated successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        
        SharedPreferences prefs = await SharedPreferences.getInstance();
        String ownerId = prefs.getString("user_id") ?? "";
        if (ownerId.isNotEmpty) {
          await ApiCacheHelper.removeCache("owner_properties_$ownerId");
          await ApiCacheHelper.removeCache("owner_dashboard_$ownerId");
        }
        AppEventBus().fire(AppEvent('refresh_owner_properties'));
        
        Navigator.pop(context, true);
      } else {
        String msg = "";
        var errors = response.data["errors"];
        if (errors != null) {
          errors.forEach((key, value) {
            msg += "${value[0]}\n";
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  msg.isNotEmpty ? msg : "Update failed")),
        );
      }
    } catch (e) {
      debugPrint("ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }

    setState(() {
      loading = false;
    });
  }

  Widget inputField(
      String label, TextEditingController ctrl,
      {TextInputType keyboardType = TextInputType.text,
      int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: keyboardType,
          maxLines: maxLines,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: ctrl.text.isNotEmpty
                      ? const Color(0xFF394965)
                      : Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                  color: Color(0xFF394965), width: 2),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildOwnerAppBar(context, "Edit Property"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            /// BASIC INFO
            Text(
              "BASIC INFO (PRE-FILLED)",
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[500],
                  letterSpacing: 1.2),
            ),
            const SizedBox(height: 12),

            inputField("Property Title", titleController),
            inputField("Description", descController,
                maxLines: 3),

            /// PROPERTY TYPE
            Text(
              "PROPERTY TYPE",
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[500],
                  letterSpacing: 1.2),
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              children:
                  ["apartment", "house", "office", "shop"]
                      .map((type) {
                bool isSelected = selectedType == type;
                return GestureDetector(
                  onTap: () =>
                      setState(() => selectedType = type),
                  child: Container(
                    margin:
                        const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF394965)
                          : Colors.white,
                      borderRadius:
                          BorderRadius.circular(6),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF394965)
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Text(
                      type[0].toUpperCase() +
                          type.substring(1),
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : Colors.black87,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            /// PRICING
            Text(
              "PRICING (PRE-FILLED)",
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[500],
                  letterSpacing: 1.2),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text("Rent",
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontWeight:
                                  FontWeight.w500)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: rentController,
                        keyboardType:
                            TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          contentPadding:
                              const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12),
                          enabledBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                            borderSide: const BorderSide(
                                color: Color(0xFF394965)),
                          ),
                          focusedBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                            borderSide: const BorderSide(
                                color: Color(0xFF394965),
                                width: 2),
                          ),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text("Deposit",
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontWeight:
                                  FontWeight.w500)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: depositController,
                        keyboardType:
                            TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          contentPadding:
                              const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12),
                          enabledBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                            borderSide: const BorderSide(
                                color: Color(0xFF394965)),
                          ),
                          focusedBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                            borderSide: const BorderSide(
                                color: Color(0xFF394965),
                                width: 2),
                          ),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            /// SAVE BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF394965),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: loading
                    ? const CircularProgressIndicator(
                        color: Colors.white)
                    : const Text(
                        "Save Changes",
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                      ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}


