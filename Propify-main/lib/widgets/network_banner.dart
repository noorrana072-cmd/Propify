import 'dart:async';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkBannerOverlay extends StatefulWidget {
  final Widget child;

  const NetworkBannerOverlay({super.key, required this.child});

  @override
  State<NetworkBannerOverlay> createState() => _NetworkBannerOverlayState();
}

class _NetworkBannerOverlayState extends State<NetworkBannerOverlay>
    with SingleTickerProviderStateMixin {
  late StreamSubscription<List<ConnectivityResult>> _subscription;
  bool _hasInternet = true;
  bool _showBanner = false;

  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    _checkInitialConnectivity();

    _subscription = Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      _handleConnectivityChange(results);
    });
  }

  Future<void> _checkInitialConnectivity() async {
    final results = await Connectivity().checkConnectivity();
    _handleConnectivityChange(results, isInitial: true);
  }

  void _handleConnectivityChange(List<ConnectivityResult> results, {bool isInitial = false}) {
    final hasConnection = !results.contains(ConnectivityResult.none);

    if (hasConnection && !_hasInternet) {
      // Reconnected
      setState(() {
        _hasInternet = true;
      });
      // Slide out after showing "Back Online" for 2 seconds
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && _hasInternet) {
          _animationController.reverse().then((_) {
            if (mounted) setState(() => _showBanner = false);
          });
        }
      });
    } else if (!hasConnection && _hasInternet) {
      // Disconnected
      setState(() {
        _hasInternet = false;
        _showBanner = true;
      });
      _animationController.forward();
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_showBanner)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SlideTransition(
              position: _slideAnimation,
              child: SafeArea(
                bottom: false,
                child: Material(
                  elevation: 6,
                  color: _hasInternet ? const Color(0xFF10B981) : const Color(0xFFF15A4A),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _hasInternet ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _hasInternet ? "Back Online" : "No Internet Connection",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
