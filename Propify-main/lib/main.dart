import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'api_constants.dart';
import 'firebase_options.dart';
import 'notification_service.dart';
import 'providers/property_provider.dart';
import 'utils/app_theme.dart';
import 'utils/app_event_bus.dart';
import 'splash_screen.dart';
import 'front_page.dart';
export 'front_page.dart';
import 'widgets/network_banner.dart';

const kPrimary    = AppTheme.textHead; // Dark text
const kAccent     = AppTheme.accent;   // Accent color
const kAccentAqua = AppTheme.accentTeal;
const kWhite      = AppTheme.cardBg;
const brandGreen  = AppTheme.brandGreen;

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    Stripe.publishableKey = ApiConstants.stripePublishableKey;
    await Stripe.instance.applySettings();

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    
    await NotificationService().init();

    await Hive.initFlutter();
    await Hive.openBox('appCache');
  } catch (e) {
    debugPrint("Initialization error: $e");
  }

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.resumed:
        debugPrint("Global App Lifecycle: RESUMED (App is in foreground)");
        AppEventBus().fire(AppEvent('resume'));
        break;
      case AppLifecycleState.paused:
        debugPrint("Global App Lifecycle: PAUSED (App is minimized to background)");
        break;
      case AppLifecycleState.inactive:
        debugPrint("Global App Lifecycle: INACTIVE");
        break;
      case AppLifecycleState.detached:
        debugPrint("Global App Lifecycle: DETACHED (App is closed/terminated)");
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Propify',
      theme: ThemeData(
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: kWhite,
        canvasColor: kWhite,
        cardColor: kWhite,
        colorScheme: const ColorScheme.light(
          surface: kWhite,
        ),
      ),
      builder: (context, child) {
        return NetworkBannerOverlay(child: child!);
      },
      home: const SplashScreen(),
    );
  }
}
