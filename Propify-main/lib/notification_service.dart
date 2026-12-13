import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'main.dart'; // To access navigatorKey
import 'manager/manager_chat_detail_screen.dart';
import 'renter/renter_chat_detail_screen.dart';
import 'owner/owner_chat_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'utils/app_event_bus.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("Handling a background message: ${message.messageId}");
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await _localNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          _handleDeepLink(response.payload!);
        }
      },
    );

    // Create a high importance channel for Android 8.0+
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel', // id
      'High Importance Notifications', // name
      description: 'This channel is used for important notifications.', // description
      importance: Importance.high,
    );

    await _localNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Set foreground notification presentation options for iOS
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Setup background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Setup foreground handler
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint("Foreground message received: ${message.notification?.title}");
      
      // Fire global event for active UIs to refresh
      final type = message.data['type']?.toString() ?? 'general';
      AppEventBus().fire(AppEvent(type, message.data));

      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        _localNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              channel.id,
              channel.name,
              channelDescription: channel.description,
              icon: '@mipmap/ic_launcher', // Ensure you have a valid icon
            ),
          ),
          payload: jsonEncode(message.data), // Optional: pass data payload
        );
      }
    });

    // Handle when app is opened from a notification (terminated state)
    FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        debugPrint("App opened from terminated state via notification: ${message.data}");
        _handleDeepLink(jsonEncode(message.data));
      }
    });

    // Handle when app is opened from a notification (background state)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("App opened from background state via notification: ${message.data}");
      _handleDeepLink(jsonEncode(message.data));
    });
  }

  void _handleDeepLink(String payloadStr) async {
    try {
      final Map<String, dynamic> data = jsonDecode(payloadStr);
      final type = data['type'];
      final chatId = data['chat_id'];
      
      if (type == 'chat') {
        final prefs = await SharedPreferences.getInstance();
        final role = prefs.getString('role');
        final myId = prefs.getString('user_id') ?? '';
        final managerIdStr = prefs.getString('manager_id') ?? '';
        final senderId = data['sender_id']?.toString() ?? '';
        final senderName = data['sender_name']?.toString() ?? 'User';
        
        final context = navigatorKey.currentContext;
        if (context == null) return;

        if (role == 'renter') {
          Navigator.push(context, MaterialPageRoute(builder: (_) => RenterChatDetailScreen(managerId: senderId, managerName: senderName, renterId: myId)));
        } else if (role == 'manager') {
          Navigator.push(context, MaterialPageRoute(builder: (_) => ManagerChatDetailScreen(otherUserId: senderId, otherUserName: senderName, managerId: managerIdStr.isNotEmpty ? managerIdStr : myId, otherUserRole: data['sender_role'] ?? 'Renter')));
        } else if (role == 'owner') {
          Navigator.push(context, MaterialPageRoute(builder: (_) => OwnerChatDetailScreen(managerId: senderId, managerName: senderName, ownerId: myId)));
        }
      }
    } catch (e) {
      debugPrint("Deep link parsing error: $e");
    }
  }

  Future<String?> getToken() async {
    try {
      String? token = await _firebaseMessaging.getToken();
      debugPrint("FCM Token: $token");
      return token;
    } catch (e) {
      debugPrint("Error getting FCM Token: $e");
      return null;
    }
  }
}
