import 'dart:math';
import 'package:flutter/material.dart';
import 'package:propify/utils/app_theme.dart';
import 'package:propify/main.dart' show FrontPage;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ─── COLORS from logo & AppTheme ──────────────────────────
  static const _navy   = AppTheme.primary;
  static const _coral  = AppTheme.accent;
  static const _cream  = Color(0xFFF0EFEB);
  static const _light  = Color(0xFFF8F7F4);

  // ─── Animation Controllers ─────────────────────────────────
  late AnimationController _bgController;
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _shimmerController;
  late AnimationController _dotsController;
  late AnimationController _pulseController;

  // ─── Animations ────────────────────────────────────────────
  late Animation<double> _bgOpacity;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<Offset> _logoSlide;
  late Animation<double> _textOpacity;
  late Animation<Offset> _textSlide;
  late Animation<double> _shimmer;
  late Animation<double> _dotsOpacity;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startSequence();
  }

  void _setupAnimations() {
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _bgOpacity = CurvedAnimation(parent: _bgController, curve: Curves.easeIn);

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoScale = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );
    _logoSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _logoController, curve: Curves.easeOut));

    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeIn),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _textController, curve: Curves.easeOut));

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _shimmer = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut),
    );

    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _dotsOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _dotsController, curve: Curves.easeIn),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 100));
    _bgController.forward();

    await Future.delayed(const Duration(milliseconds: 300));
    _logoController.forward();

    await Future.delayed(const Duration(milliseconds: 700));
    _textController.forward();
    _shimmerController.repeat();

    await Future.delayed(const Duration(milliseconds: 400));
    _dotsController.forward();

    await Future.delayed(const Duration(milliseconds: 2500));
    if (!mounted) return;
    _pulseController.stop();
    _shimmerController.stop();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const FrontPage()),
    );
  }

  @override
  void dispose() {
    _bgController.dispose();
    _logoController.dispose();
    _textController.dispose();
    _shimmerController.dispose();
    _dotsController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F4),
      body: FadeTransition(
        opacity: _bgOpacity,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_light, _cream, Color(0xFFE8E6E0)],
            ),
          ),
          child: Stack(
            children: [
              // ── Decorative circles ──
              Positioned(
                top: -80, right: -60,
                child: _DecorCircle(color: _navy.withAlpha(15), size: 260),
              ),
              Positioned(
                bottom: -100, left: -80,
                child: _DecorCircle(color: _coral.withAlpha(20), size: 320),
              ),
              Positioned(
                top: 120, left: -40,
                child: _DecorCircle(color: _navy.withAlpha(10), size: 160),
              ),
              Positioned(
                bottom: 160, right: -30,
                child: _DecorCircle(color: _coral.withAlpha(13), size: 120),
              ),

              // ── Floating dots ──
              ..._buildFloatingDots(),

              // ── Main content ──
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // LOGO with pulse
                    ScaleTransition(
                      scale: _pulse,
                      child: SlideTransition(
                        position: _logoSlide,
                        child: FadeTransition(
                          opacity: _logoOpacity,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: _buildLogo(),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 36),

                    // PROPIFY TEXT + tagline
                    SlideTransition(
                      position: _textSlide,
                      child: FadeTransition(
                        opacity: _textOpacity,
                        child: Column(
                          children: [
                            // Shimmer "Propify"
                            AnimatedBuilder(
                              animation: _shimmer,
                              builder: (context, child) {
                                final sv = _shimmer.value;
                                return ShaderMask(
                                  shaderCallback: (bounds) {
                                    return LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: const [
                                        _navy,
                                        _navy,
                                        Colors.white,
                                        _coral,
                                        _navy,
                                        _navy,
                                      ],
                                      stops: [
                                        0.0,
                                        (sv - 0.3).clamp(0.0, 1.0),
                                        sv.clamp(0.0, 1.0),
                                        (sv + 0.08).clamp(0.0, 1.0),
                                        (sv + 0.3).clamp(0.0, 1.0),
                                        1.0,
                                      ],
                                    ).createShader(bounds);
                                  },
                                  child: child,
                                );
                              },
                              child: RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'P',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 52,
                                        fontWeight: FontWeight.w800,
                                        color: _coral,
                                        letterSpacing: -1,
                                        height: 1,
                                      ),
                                    ),
                                    const TextSpan(
                                      text: 'ropify',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 52,
                                        fontWeight: FontWeight.w800,
                                        color: _navy,
                                        letterSpacing: -1,
                                        height: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),

                            // Tagline
                            Text(
                              'Find your perfect home',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: _navy.withAlpha(140),
                                letterSpacing: 1.5,
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Decorative line
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 30,
                                  height: 1.5,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      Colors.transparent,
                                      _navy.withAlpha(76),
                                    ]),
                                    borderRadius: BorderRadius.circular(1),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 6, height: 6,
                                  decoration: BoxDecoration(
                                    color: _coral,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: _coral.withAlpha(100),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 30,
                                  height: 1.5,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      _navy.withAlpha(76),
                                      Colors.transparent,
                                    ]),
                                    borderRadius: BorderRadius.circular(1),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 70),

                    // Loading dots
                    FadeTransition(
                      opacity: _dotsOpacity,
                      child: const _AnimatedDots(),
                    ),
                  ],
                ),
              ),

              // Version badge
              Positioned(
                bottom: 40, left: 0, right: 0,
                child: FadeTransition(
                  opacity: _dotsOpacity,
                  child: Center(
                    child: Text(
                      'v1.0.0',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: _navy.withAlpha(76),
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 130,
      height: 130,
      decoration: BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: _navy.withAlpha(25),
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: Image.asset(
          'assets/icons/app_icon.png',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }

  List<Widget> _buildFloatingDots() {
    final size = MediaQuery.of(context).size;
    final random = Random(42);
    return List.generate(12, (i) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final dotSize = 4.0 + random.nextDouble() * 6;
      final color = i % 3 == 0 ? _coral : _navy;
      return Positioned(
        left: x, top: y,
        child: FadeTransition(
          opacity: _dotsOpacity,
          child: Container(
            width: dotSize, height: dotSize,
            decoration: BoxDecoration(
              color: color.withAlpha(30),
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    });
  }
}

// ── Decorative Circle ──────────────────────────────────────
class _DecorCircle extends StatelessWidget {
  final Color color;
  final double size;
  const _DecorCircle({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ── Animated Loading Dots ──────────────────────────────────
class _AnimatedDots extends StatefulWidget {
  const _AnimatedDots();

  @override
  State<_AnimatedDots> createState() => _AnimatedDotsState();
}

class _AnimatedDotsState extends State<_AnimatedDots>
    with TickerProviderStateMixin {
  static const _navy  = AppTheme.primary;
  static const _coral = AppTheme.accent;

  late List<AnimationController> _controllers;
  late List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(3, (_) => AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    ));
    _anims = _controllers.map((c) => Tween<double>(begin: 0.0, end: -10.0)
        .animate(CurvedAnimation(parent: c, curve: Curves.easeInOut)))
        .toList();
    _startLoop();
  }

  Future<void> _startLoop() async {
    while (mounted) {
      for (int i = 0; i < _controllers.length; i++) {
        if (!mounted) return;
        _controllers[i].forward();
        await Future.delayed(const Duration(milliseconds: 150));
      }
      await Future.delayed(const Duration(milliseconds: 300));
      for (final c in _controllers) {
        if (!mounted) return;
        c.reverse();
      }
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = [_navy, _coral, _navy];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) => AnimatedBuilder(
        animation: _anims[i],
        builder: (_, __) => Transform.translate(
          offset: Offset(0, _anims[i].value),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == 1 ? 10 : 8,
            height: i == 1 ? 10 : 8,
            decoration: BoxDecoration(
              color: colors[i].withAlpha(i == 1 ? 230 : 127),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: colors[i].withAlpha(76),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
      )),
    );
  }
}
