import 'package:flutter/foundation.dart';
import 'dart:async';

class AppEvent {
  final String type; // 'chat', 'notification', 'maintenance', 'payment', 'resume', 'general'
  final Map<String, dynamic>? data;

  AppEvent(this.type, [this.data]);

  @override
  String toString() => 'AppEvent(type: $type, data: $data)';
}

class AppEventBus {
  static final AppEventBus _instance = AppEventBus._internal();
  factory AppEventBus() => _instance;
  AppEventBus._internal();

  final StreamController<AppEvent> _controller = StreamController<AppEvent>.broadcast();

  Stream<AppEvent> get stream => _controller.stream;

  void fire(AppEvent event) {
    debugPrint("AppEventBus: Firing event $event");
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }
}
