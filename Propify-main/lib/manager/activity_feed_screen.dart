import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:propify/api_constants.dart';

class ManagerActivityFeedScreen extends StatefulWidget {
  final List initialActivities;
  final String managerId;

  const ManagerActivityFeedScreen({
    super.key,
    required this.initialActivities,
    required this.managerId,
  });

  @override
  State<ManagerActivityFeedScreen> createState() => _ManagerActivityFeedScreenState();
}

class _ManagerActivityFeedScreenState extends State<ManagerActivityFeedScreen> {
  late List _activities;
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  // Theme Colors consistent with Manager Screen
  final Color _kNavy = const Color(0xFF212E43);
  final Color _kCyan = const Color(0xFF394965);
  final Color _kDivider = const Color(0xFFE5EFF5);
  final Color _kSuccess = const Color(0xFF2CA363);
  final Color _kWarning = const Color(0xFFF15A4A);

  @override
  void initState() {
    super.initState();
    _activities = List.from(widget.initialActivities);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshActivities() async {
    setState(() => _isLoading = true);
    try {
      final url = Uri.parse(
          "${ApiConstants.apiUrl}manager_dashboard?manager_id=${widget.managerId}");
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _activities = data['data']['activity_feed'] ?? [];
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Filter activities based on search query
    final filteredActivities = _activities.where((activity) {
      final title = (activity['title'] ?? '').toString().toLowerCase();
      final subtitle = (activity['subtitle'] ?? '').toString().toLowerCase();
      return title.contains(_searchQuery) || subtitle.contains(_searchQuery);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: _kNavy, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: _kCyan,
                shape: BoxShape.circle,
              ),
              child: ClipOval(child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                'Activity Feed',
                style: TextStyle(
                  color: _kNavy,
                  fontWeight: FontWeight.bold,
                  fontSize: 16.0,
                  fontFamily: 'Poppins',
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _kCyan.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kCyan.withOpacity(0.3), width: 0.8),
              ),
              child: const Text(
                "Manager",
                style: TextStyle(
                  color: Color(0xFF394965),
                  fontSize: 8.0,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _kDivider),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          if (_activities.isNotEmpty)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F9FA),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: _kDivider),
                ),
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: _kNavy, fontSize: 14, fontFamily: 'Poppins'),
                  decoration: InputDecoration(
                    hintText: 'Search activities...',
                    hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13, fontFamily: 'Poppins'),
                    prefixIcon: Icon(Icons.search_rounded, color: _kCyan.withOpacity(0.6), size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? GestureDetector(
                            onTap: () => _searchController.clear(),
                            child: Icon(Icons.clear_rounded, color: _kCyan, size: 18),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
            ),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: _kCyan))
                : RefreshIndicator(
                    color: _kCyan,
                    onRefresh: _refreshActivities,
                    child: filteredActivities.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filteredActivities.length,
                            itemBuilder: (context, index) {
                              final activity = filteredActivities[index];
                              IconData icon = Icons.info_outline;
                              Color color = _kCyan;
                              if (activity['type'] == 'warning') {
                                icon = Icons.pending_actions_rounded;
                                color = _kWarning;
                              } else if (activity['type'] == 'info') {
                                icon = Icons.construction_rounded;
                                color = _kNavy;
                              } else if (activity['type'] == 'success') {
                                icon = Icons.check_circle_rounded;
                                color = _kSuccess;
                              }

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildActivityItem(
                                  icon: icon,
                                  iconBg: color.withOpacity(0.1),
                                  iconColor: color,
                                  title: activity['title'] ?? "",
                                  subtitle: activity['subtitle'] ?? "",
                                  trailingText: activity['trailingText'] ?? "",
                                  trailingColor: color,
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _kCyan.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _searchQuery.isNotEmpty ? Icons.search_off_rounded : Icons.notifications_none_rounded,
                size: 54,
                color: _kCyan,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _searchQuery.isNotEmpty ? 'No matches found' : 'No activities yet',
              style: TextStyle(
                color: _kNavy,
                fontWeight: FontWeight.bold,
                fontSize: 18,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Try searching with different terms or check your query.'
                  : 'Check back later for any updates or system notifications.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF7A8899),
                fontSize: 13,
                fontFamily: 'Poppins',
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String trailingText,
    required Color trailingColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: _kDivider),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: _kNavy,
                    fontFamily: 'Poppins',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF7A8899),
                    fontSize: 11.5,
                    fontFamily: 'Poppins',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: trailingColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              trailingText,
              style: TextStyle(
                color: trailingColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
