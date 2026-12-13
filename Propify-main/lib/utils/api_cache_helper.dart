import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../main.dart';
import '../login_screen.dart';

class ApiCacheHelper {
  static final Map<String, int> _lastFetchTimeMap = {};

  /// Removes a specific cache key and its fetch timestamp
  static Future<void> removeCache(String cacheKey) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(cacheKey);
    _lastFetchTimeMap.remove(cacheKey);
  }

  /// Fetches data with an Offline-First approach.
  /// 1. Immediately returns cached data if available via [onData].
  /// 2. Skips redundant network calls if fetched within [ttlSeconds] (default 3s).
  /// 3. Fetches fresh data from network if cache is stale or [forceRefresh] is true.
  /// 4. Saves fresh data to cache and returns it via [onData].
  static Future<void> fetchWithCache({
    required String cacheKey,
    required String apiUrl,
    Map<String, dynamic>? queryParameters,
    dynamic data,
    required Function(dynamic jsonResponse) onData,
    Function(String error)? onError,
    bool isPost = false,
    int ttlSeconds = 3,
    bool forceRefresh = false,
  }) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();

      // 1. Check local cache and return instantly
      String cachedString = prefs.getString(cacheKey) ?? "";
      bool hasCache = cachedString.isNotEmpty;

      if (hasCache) {
        try {
          var decoded = json.decode(cachedString);
          onData(decoded); // Send cached data to UI instantly
        } catch (e) {
          debugPrint("CACHE Decode Error for $cacheKey: $e");
        }
      }

      // 2. Smart TTL Check: Skip network hit if data was fetched very recently
      final int now = DateTime.now().millisecondsSinceEpoch;
      final int? lastFetch = _lastFetchTimeMap[cacheKey];
      if (hasCache && !forceRefresh && lastFetch != null && (now - lastFetch) < (ttlSeconds * 1000)) {
        debugPrint("CACHE FRESH [$cacheKey]: Skipping redundant network call (${(now - lastFetch) / 1000}s ago)");
        return;
      }

      _lastFetchTimeMap[cacheKey] = now;

      // 2. Fetch fresh data from API in background
      Response response;
      Dio dio = Dio();
      dio.options.headers["Accept"] = "application/json";
      dio.options.connectTimeout = const Duration(seconds: 60);
      dio.options.receiveTimeout = const Duration(seconds: 60);

      if (isPost) {
        // Use FormData if the data is a map, otherwise pass as is
        dynamic finalData = data;
        if (data is Map<String, dynamic> && data.isNotEmpty) {
           finalData = FormData.fromMap(data);
        } else if (data is FormData) {
           finalData = data;
        }
        
        response = await dio.post(apiUrl, data: finalData, queryParameters: queryParameters);
      } else {
        response = await dio.get(apiUrl, queryParameters: queryParameters);
      }

      if (response.statusCode == 200) {
        // Handle case where response.data is already a String
        Map<String, dynamic> finalResponseMap;
        String stringToSave;
        
        if (response.data is String) {
          finalResponseMap = json.decode(response.data);
          stringToSave = response.data;
        } else {
          finalResponseMap = response.data;
          stringToSave = json.encode(response.data);
        }

        // 3. Save new data to cache
        await prefs.setString(cacheKey, stringToSave);
        
        // 4. Send fresh data to UI
        onData(finalResponseMap);
      } else {
        if (onError != null) onError("Server returned status code: ${response.statusCode}");
      }
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 401) {
        _handleSessionExpiry();
        return;
      }
      if (onError != null) onError(e.toString());
      debugPrint("API Fetch Error for $cacheKey: $e");
    }
  }

  static Future<void> _handleSessionExpiry() async {
    debugPrint("SESSION EXPIRED: Redirecting to login...");
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // Clear local session

    final context = navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Your session has expired. Please log in again."),
          backgroundColor: Colors.red,
        ),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}
