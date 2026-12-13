import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api_constants.dart';

final propertyNotifierProvider = ChangeNotifierProvider((ref) => PropertyProvider());

class PropertyProvider extends ChangeNotifier {
  List _properties = [];
  bool _isLoading = true;
  String _errorMessage = '';

  List get properties => _properties;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  final String _boxName = 'appCache';
  final String _cacheKey = 'renter_properties';
  Timer? _pollingTimer;

  PropertyProvider() {
    fetchProperties();
    _startPolling();
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      fetchProperties();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchProperties() async {
    if (_properties.isEmpty) {
      _isLoading = true;
      notifyListeners();
    }

    var box = Hive.box(_boxName);

    // Load from cache first
    if (box.containsKey(_cacheKey)) {
      String cachedData = box.get(_cacheKey);
      _properties = _parseData(cachedData);
      _isLoading = false;
      notifyListeners();
      // Continue to fetch from API in background
    }

    var connectivityResult = await (Connectivity().checkConnectivity());
    if (connectivityResult == ConnectivityResult.none && _properties.isNotEmpty) {
      // No internet and we have cached data, don't show error
      return;
    } else if (connectivityResult == ConnectivityResult.none && _properties.isEmpty) {
      _errorMessage = 'No internet connection';
      _isLoading = false;
      notifyListeners();
      return;
    }

    var url = Uri.parse("${ApiConstants.apiUrl}renter_properties");

    try {
      var response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        var responseBody = response.body;
        // Save to cache
        box.put(_cacheKey, responseBody);

        _properties = _parseData(responseBody);
        _errorMessage = '';
      } else if (_properties.isEmpty) {
        _errorMessage = "Failed to load properties. Status: ${response.statusCode}";
      }
    } catch (e) {
      if (_properties.isEmpty) {
        _errorMessage = "Failed to load properties. Check your connection.";
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  List _parseData(String jsonString) {
    var data = json.decode(jsonString);
    final loaded = List.from(data['data'] ?? []);
    loaded.sort((a, b) => (int.tryParse(b['id'].toString()) ?? 0)
        .compareTo(int.tryParse(a['id'].toString()) ?? 0));
    return loaded;
  }
}
