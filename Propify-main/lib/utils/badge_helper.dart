import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:propify/api_constants.dart';
import 'package:propify/utils/app_event_bus.dart';

class BadgeHelper {
  static Future<void> clearNotificationsByType({required String role, required String type}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? prefs.getInt('user_id')?.toString();
      if (userId == null || userId.isEmpty) return;

      final endpoint = role == 'renter' ? 'renter_notifications_read' : '$role/notifications/read';
      final url = '${ApiConstants.apiUrl}$endpoint';

      debugPrint("BadgeHelper: Clearing notifications of type '$type' for $role (User: $userId)");

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'renter_id': userId, // support both keys in backend
          'type': type,
        }),
      );

      if (response.statusCode == 200) {
        debugPrint("BadgeHelper: Successfully cleared notifications of type '$type'");
        AppEventBus().fire(AppEvent('notification'));
      } else {
        debugPrint("BadgeHelper: Failed to clear notifications, status code: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("BadgeHelper Error: $e");
    }
  }
}
