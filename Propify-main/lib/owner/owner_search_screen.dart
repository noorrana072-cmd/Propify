import 'package:flutter/material.dart';
import 'package:propify/api_constants.dart';
import 'package:propify/owner/owner_property_details_screen.dart';
import 'package:propify/owner/total_assets_screen.dart';
import 'package:propify/owner/rental_applications_screen.dart';
import 'package:propify/owner/owner_financial_reports_screen.dart';
import 'package:propify/owner/owner_chat_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OwnerSearchScreen extends StatefulWidget {
  final List<dynamic> myProperties;
  final String ownerUsername;

  const OwnerSearchScreen({
    super.key,
    required this.myProperties,
    required this.ownerUsername,
  });

  @override
  State<OwnerSearchScreen> createState() => _OwnerSearchScreenState();
}

class _OwnerSearchScreenState extends State<OwnerSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<dynamic> _searchResults = [];
  List<Map<String, String>> _assignedManagers = [];
  String _ownerId = '';

  @override
  void initState() {
    super.initState();
    _extractManagers();
    _getOwnerId();
  }

  Future<void> _getOwnerId() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _ownerId = (prefs.get('user_id') ?? '').toString();
      });
    }
  }

  void _extractManagers() {
    for (var prop in widget.myProperties) {
      final mId = prop['manager_id']?.toString() ?? '';
      final mName = prop['manager_name']?.toString() ?? '';
      final mPhone = prop['manager_phone']?.toString() ?? '';
      
      // Exclude self-managed
      if (mId.isNotEmpty && mId != '0' && mId != 'null' && mName != widget.ownerUsername) {
        bool alreadyAdded = _assignedManagers.any((m) => m['id'] == mId);
        if (!alreadyAdded) {
          _assignedManagers.add({
            'id': mId,
            'name': mName,
            'phone': mPhone,
          });
        }
      }
    }
  }

  void _updateSearch(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _searchResults = [];
      } else {
        final q = query.toLowerCase();
        _searchResults = widget.myProperties.where((p) {
          final title = p['title']?.toString().toLowerCase() ?? '';
          final city = p['city']?.toString().toLowerCase() ?? '';
          final rent = p['rent_amount']?.toString() ?? '';
          return title.contains(q) || city.contains(q) || rent.contains(q);
        }).toList();
      }
    });
  }

  Widget _chip(String label, VoidCallback onTap) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      backgroundColor: const Color(0xFF394965).withOpacity(0.1),
      labelStyle: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
      side: BorderSide.none,
      onPressed: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      body: SafeArea(
        child: Column(
          children: [
            // SEARCH BAR HEADER
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF212E43), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F9FA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        onChanged: _updateSearch,
                        style: const TextStyle(color: Color(0xFF212E43), fontSize: 14, fontFamily: 'Poppins'),
                        decoration: InputDecoration(
                          hintText: "Search properties...",
                          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13, fontFamily: 'Poppins'),
                          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF394965), size: 20),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 18, color: Colors.grey),
                                  onPressed: () {
                                    _searchController.clear();
                                    _updateSearch('');
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // CONTENT
            Expanded(
              child: _searchQuery.isEmpty ? _buildEmptyState() : _buildSearchResults(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Quick Links",
              style: TextStyle(fontSize: 14, color: Color(0xFF212E43), fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip("Properties", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const TotalAssetsScreen()));
              }),
              _chip("Applications", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const RentalApplicationsScreen()));
              }),
              _chip("Reports", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const OwnerFinancialReportsScreen()));
              }),
            ],
          ),
          
          if (_assignedManagers.isNotEmpty) ...[
            const SizedBox(height: 32),
            const Text("Assigned Managers",
                style: TextStyle(fontSize: 14, color: Color(0xFF212E43), fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _assignedManagers.length,
                separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade100, indent: 60),
                itemBuilder: (context, index) {
                  final manager = _assignedManagers[index];
                  final initials = manager['name']!.isNotEmpty ? manager['name']![0].toUpperCase() : 'M';
                  
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF394965).withOpacity(0.1),
                      child: Text(initials, style: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold)),
                    ),
                    title: Text(manager['name']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF212E43))),
                    subtitle: Text("Property Manager", style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                    trailing: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF394965).withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: Color(0xFF394965)),
                    ),
                    onTap: () {
                      if (_ownerId.isEmpty) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OwnerChatDetailScreen(
                            managerId: manager['id']!,
                            managerName: manager['name']!,
                            ownerId: _ownerId,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 48, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              "No properties found for '$_searchQuery'",
              style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.w500, fontFamily: 'Poppins'),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final prop = _searchResults[index];
        String rawImage = prop["image"]?.toString() ?? "";
        String imageUrl = rawImage.startsWith("http") ? rawImage : ApiConstants.baseUrl + rawImage;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF212E43).withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                imageUrl,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 60,
                  height: 60,
                  color: Colors.grey[100],
                  child: const Icon(Icons.image_not_supported, size: 24, color: Colors.grey),
                ),
              ),
            ),
            title: Text(
              prop['title'] ?? 'Unknown Property',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF212E43), fontFamily: 'Poppins'),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  const Icon(Icons.location_on, size: 12, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      "${prop['city'] ?? 'No City'}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.grey, fontFamily: 'Poppins'),
                    ),
                  ),
                ],
              ),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "PKR ${prop['rent_amount'] ?? '0'}",
                  style: const TextStyle(color: Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'Poppins'),
                ),
                const SizedBox(height: 4),
                const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
              ],
            ),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PropertyDetailsScreen(
                    propertyId: prop["id"].toString(),
                    passedImageUrl: imageUrl,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
