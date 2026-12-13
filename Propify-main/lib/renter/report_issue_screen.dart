import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:propify/api_constants.dart';

class ReportIssueScreen extends StatefulWidget {
  final int renterId;
  final int propertyId;

  const ReportIssueScreen({
    super.key,
    required this.renterId,
    required this.propertyId,
  });

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  List<dynamic> categories = [];
  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;
  String? selectedCategory;
  String? selectedCategoryId;
  String? selectedPriority;

  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController otherCategoryController = TextEditingController();
  List<File> photos = [];
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    otherCategoryController.dispose();
    super.dispose();
  }

  Future<void> fetchCategories() async {
    try {
      final response = await http.get(
        Uri.parse(
          '${ApiConstants.apiUrl}renter_maintenance_categories',
        ),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == true) {
          // âœ… FIX: Server already has "Other" with id=12
          // Manually add karne ki zaroorat NAHI â€” direct use karo
          List<dynamic> apiCategories = data['categories'];

          setState(() {
            categories = apiCategories;
            isLoading = false;
          });
        } else {
          setState(() {
            errorMessage = 'Failed to load categories';
            isLoading = false;
          });
        }
      } else {
        setState(() {
          errorMessage = 'Error: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Network error: $e';
        isLoading = false;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );
      if (pickedFile != null) {
        setState(() {
          photos.add(File(pickedFile.path));
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking image: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Add Photos',
              style: TextStyle(
                color: Color(0xFF333D47),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildImagePickerOption(
                  icon: Icons.camera_alt,
                  label: 'Camera',
                  onTap: () => _pickImage(ImageSource.camera),
                ),
                _buildImagePickerOption(
                  icon: Icons.photo_library,
                  label: 'Gallery',
                  onTap: () => _pickImage(ImageSource.gallery),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePickerOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F8F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF6B8CA8), size: 30),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Color(0xFF333D47), fontSize: 12),
          ),
        ],
      ),
    );
  }

  void _removePhoto(int index) {
    setState(() {
      photos.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        iconTheme: const IconThemeData(color: Color(0xFF394965)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF394965)),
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
                  const Text('Report Issue',
                    style: TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 16),
                    overflow: TextOverflow.ellipsis
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF047857).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF047857).withOpacity(0.3), width: 1),
                    ),
                    child: const Text(
                      "Renter",
                      style: TextStyle(
                        color: Color(0xFF047857),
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
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF394965)),
            )
          : errorMessage != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        isLoading = true;
                        errorMessage = null;
                      });
                      fetchCategories();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF394965),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // CATEGORY Section
                    const Text(
                      "CATEGORY",
                      style: TextStyle(
                        color: Color(0xFF333D47),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),

                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 2.0,
                          ),
                      itemCount: categories.length,
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        final isSelected = selectedCategory == category['name'];
                        return _buildCategoryItem(
                          category['name'],
                          isSelected,
                          () {
                            setState(() {
                              selectedCategory = category['name'];
                              selectedCategoryId = category['id'].toString();
                              if (category['name'] != 'Other') {
                                otherCategoryController.clear();
                              }
                            });
                          },
                        );
                      },
                    ),

                    // "Other" extra text field
                    if (selectedCategory == 'Other') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: otherCategoryController,
                        style: const TextStyle(
                          color: Color(0xFF333D47),
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: "Please specify the issue category",
                          hintStyle: const TextStyle(
                            color: Color(0xFF7A8B99),
                            fontSize: 14,
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Color(0xFFDDE3E8)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Color(0xFFDDE3E8)),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // ISSUE DETAILS Section
                    const Text(
                      "ISSUE DETAILS",
                      style: TextStyle(
                        color: Color(0xFF333D47),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),

                    const Text(
                      "Issue Title *",
                      style: TextStyle(
                        color: Color(0xFF7A8B99),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      style: const TextStyle(color: Color(0xFF333D47), fontSize: 14),
                      decoration: InputDecoration(
                        hintText: "Enter issue title",
                        hintStyle: const TextStyle(
                          color: Color(0xFF7A8B99),
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFDDE3E8)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFDDE3E8)),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      "Description *",
                      style: TextStyle(
                        color: Color(0xFF7A8B99),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      style: const TextStyle(color: Color(0xFF333D47), fontSize: 14),
                      decoration: InputDecoration(
                        hintText: "Enter issue description",
                        hintStyle: const TextStyle(
                          color: Color(0xFF7A8B99),
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFDDE3E8)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFDDE3E8)),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // PRIORITY LEVEL Section
                    const Text(
                      "PRIORITY LEVEL",
                      style: TextStyle(
                        color: Color(0xFF333D47),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _buildPriorityButton(
                            "Low",
                            Icons.arrow_downward,
                            const Color(0xFF394965),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildPriorityButton(
                            "Medium",
                            Icons.remove,
                            Colors.orange,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildPriorityButton(
                            "High",
                            Icons.arrow_upward,
                            Colors.red,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // PHOTOS Section
                    const Text(
                      "PHOTOS (OPTIONAL)",
                      style: TextStyle(
                        color: Color(0xFF333D47),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 10),

                    SizedBox(
                      height: 80,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          GestureDetector(
                            onTap: _showImagePickerOptions,
                            child: Container(
                              width: 70,
                              height: 70,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFDDE3E8),
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.add_a_photo_outlined,
                                color: Color(0xFF394965),
                                size: 30,
                              ),
                            ),
                          ),
                          ...List.generate(photos.length, (index) {
                            return Container(
                              width: 80,
                              height: 80,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                image: DecorationImage(
                                  image: FileImage(photos[index]),
                                  fit: BoxFit.cover,
                                ),
                              ),
                              child: Stack(
                                children: [
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: GestureDetector(
                                      onTap: () => _removePhoto(index),
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.6),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSubmitting ? null : _submitReport,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF394965),
                          disabledBackgroundColor: const Color(0xFF394965).withOpacity(0.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                "Submit Issue",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCategoryItem(String name, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF394965) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF394965)
                : const Color(0xFFDDE3E8),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF394965).withOpacity(0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : null,
        ),
        child: Center(
          child: Text(
            name,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF7A8B99),
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPriorityButton(String level, IconData icon, Color color) {
    final isSelected = selectedPriority == level;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedPriority = level;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFDDE3E8),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? Colors.white : color, size: 16),
            const SizedBox(width: 6),
            Text(
              level,
              style: TextStyle(
                color: isSelected ? Colors.white : color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // â”€â”€â”€ Validation â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  bool _validate() {
    if (selectedCategory == null) {
      _showSnack('Please select a category');
      return false;
    }
    if (selectedCategory == 'Other' &&
        otherCategoryController.text.trim().isEmpty) {
      _showSnack('Please specify the issue category');
      return false;
    }
    if (titleController.text.trim().isEmpty) {
      _showSnack('Please enter issue title');
      return false;
    }
    if (descriptionController.text.trim().isEmpty) {
      _showSnack('Please enter description');
      return false;
    }
    if (selectedPriority == null) {
      _showSnack('Please select priority level');
      return false;
    }
    return true;
  }

  void _showSnack(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : const Color(0xFF394965),
      ),
    );
  }

  // â”€â”€â”€ API Submit â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _submitReport() async {
    if (!_validate()) return;

    setState(() => isSubmitting = true);

    try {
      final uri = Uri.parse(
        '${ApiConstants.apiUrl}renter_submit_issue',
      );

      final request = http.MultipartRequest('POST', uri);

      // â”€â”€ Required fields â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
      request.fields['renter_id'] = widget.renterId.toString();
      request.fields['property_id'] = widget.propertyId.toString();

      // âœ… MAIN FIX:
      // Pehle code mein "Other" ko manually id='other' (string) de rahe the
      // Lekin server pe "Other" ki real ID = 12 hai
      // Ab hum directly server se aayi ID use karte hain â€” koi issue nahi
      request.fields['category_id'] = selectedCategoryId!;

      request.fields['title'] = titleController.text.trim();

      // Agar "Other" select hai toh user ki specification description mein add karo
      if (selectedCategory == 'Other' &&
          otherCategoryController.text.trim().isNotEmpty) {
        request.fields['description'] =
            '[Category Specification: ${otherCategoryController.text.trim()}]\n'
            '${descriptionController.text.trim()}';
      } else {
        request.fields['description'] = descriptionController.text.trim();
      }

      // API expects: low | medium | high (lowercase)
      request.fields['priority'] = selectedPriority!.toLowerCase();

      // â”€â”€ Optional: images â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
      for (final photo in photos) {
        request.files.add(
          await http.MultipartFile.fromPath('images[]', photo.path),
        );
      }

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamedResponse);

      setState(() => isSubmitting = false);

      debugPrint('Status: ${response.statusCode}');
      debugPrint('Body: ${response.body}');

      Map<String, dynamic> data = {};
      try {
        data = json.decode(response.body);
      } catch (_) {
        _showSnack('Unexpected server response. Please try again.');
        return;
      }

      if (response.statusCode == 200 && data['status'] == true) {
        if (!mounted) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: const [
                Icon(Icons.check_circle, color: const Color(0xFF394965), size: 28),
                SizedBox(width: 8),
                Text('Success', style: TextStyle(color: const Color(0xFF394965), fontWeight: FontWeight.bold)),
              ],
            ),
            content: const Text(
              'Report issue successfully',
              style: TextStyle(color: const Color(0xFF394965), fontSize: 16, fontWeight: FontWeight.w600),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text(
                  'Done',
                  style: TextStyle(color: const Color(0xFF394965), fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      } else {
        String errorMsg = 'Submission failed. Please try again.';
        if (data['errors'] != null) {
          final errors = data['errors'] as Map<String, dynamic>;
          errorMsg = errors.values
              .expand((e) => (e as List).cast<String>())
              .join('\n');
        } else if (data['message'] != null) {
          errorMsg = data['message'];
        }
        _showSnack(errorMsg);
      }
    } catch (e) {
      setState(() => isSubmitting = false);
      _showSnack('Network error: $e');
    }
  }
}

