import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:royalcontinent/controllers/auth_controller.dart';
import 'package:royalcontinent/utils/app_routes.dart';
import 'package:royalcontinent/utils/app_theme.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with TickerProviderStateMixin {
  late final AnimationController _masterCtrl;

  late final Animation<double> _collageFade;
  late final Animation<Offset> _collageSlide;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _dotsFade;
  late final Animation<double> _barsFade;

  final List<String> _assetImages = [
    'assets/hotel1.jpeg',
    'assets/hotel2.jpeg',
    'assets/hotel3.jpeg',
    'assets/hotel4.jpeg',
  ];

  @override
  void initState() {
    super.initState();

    _masterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    // Collage fades in first (0–40%)
    _collageFade = CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.0, 0.40, curve: Curves.easeOut),
    );
    _collageSlide = Tween<Offset>(
      begin: const Offset(0, -0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.0, 0.40, curve: Curves.easeOut),
    ));

    // 3-bar accent (20–50%)
    _barsFade = CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.20, 0.50, curve: Curves.easeOut),
    );

    // Tagline (35–70%)
    _taglineFade = CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.35, 0.70, curve: Curves.easeOut),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.35, 0.70, curve: Curves.easeOut),
    ));

    // Dots (65–100%)
    _dotsFade = CurvedAnimation(
      parent: _masterCtrl,
      curve: const Interval(0.65, 1.0, curve: Curves.easeOut),
    );

    _masterCtrl.forward();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    final authCtrl = Get.find<AuthController>();

    // Wait until AuthController finishes loading token/profile and (if needed)
    // validating the token by fetching user details.
    // authInitialized is an RxBool; wait until it becomes true.
    const maxWait = Duration(seconds: 8);
    final start = DateTime.now();
    while (!authCtrl.authInitialized.value) {
      if (DateTime.now().difference(start) > maxWait) break;
      await Future.delayed(const Duration(milliseconds: 50));
    }



    if (!mounted) return;

    if (authCtrl.isLoggedIn.value) {
      Get.offNamed(AppRoutes.main);
    } else {
      Get.offNamed(AppRoutes.login);
    }
  }


  @override
  void dispose() {
    _masterCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F0),
      body: Stack(
        children: [
          // Subtle warm radial glow — top
          Positioned(
            top: -size.height * 0.12,
            left: -size.width * 0.15,
            child: Container(
              width: size.width * 1.3,
              height: size.width * 1.3,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withOpacity(0.06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // ── Polaroid collage (top 58%) ──────────────────────────
                Expanded(
                  flex: 58,
                  child: FadeTransition(
                    opacity: _collageFade,
                    child: SlideTransition(
                      position: _collageSlide,
                      child: _PolaroidCollage(assetPaths: _assetImages),
                    ),
                  ),
                ),

                // ── Brand copy (bottom 42%) ─────────────────────────────
                Expanded(
                  flex: 42,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 3-bar accent
                        FadeTransition(
                          opacity: _barsFade,
                          child: _buildBarsAccent(),
                        ),

                        const SizedBox(height: 20),

                        // Tagline
                        FadeTransition(
                          opacity: _taglineFade,
                          child: SlideTransition(
                            position: _taglineSlide,
                            child: _buildTagline(),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Dot indicator
                        // FadeTransition(
                        //   opacity: _dotsFade,
                        //   child: const Row(
                        //     mainAxisAlignment: MainAxisAlignment.center,
                        //     children: [
                        //       _Dot(active: true),
                        //       SizedBox(width: 6),
                        //       _Dot(active: false),
                        //       SizedBox(width: 6),
                        //       _Dot(active: false),
                        //     ],
                        //   ),
                        // ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarsAccent() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          height: 3,
          width: 48,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Container(
          height: 3,
          width: 32,
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Container(
          height: 3,
          width: 20,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  Widget _buildTagline() {
    return Column(
      children: [
        Text(
          'Discover your perfect stay',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
            letterSpacing: -0.3,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Luxury hotel booking made beautifully simple.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textMuted,
            height: 1.55,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Polaroid collage with staggered per-card animations
// ─────────────────────────────────────────────────────────────────────────────
class _PolaroidCollage extends StatefulWidget {
  final List<String> assetPaths;
  const _PolaroidCollage({required this.assetPaths});

  @override
  State<_PolaroidCollage> createState() => _PolaroidCollageState();
}

class _PolaroidCollageState extends State<_PolaroidCollage>
    with TickerProviderStateMixin {
  final List<AnimationController> _cardCtrls = [];
  final List<Animation<double>> _cardFades = [];
  final List<Animation<Offset>> _cardSlides = [];

  @override
  void initState() {
    super.initState();
    final delays = [0, 120, 240, 360];

    for (int i = 0; i < 4; i++) {
      final ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      );
      _cardCtrls.add(ctrl);
      _cardFades.add(CurvedAnimation(parent: ctrl, curve: Curves.easeOut));
      _cardSlides.add(
        Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: ctrl, curve: Curves.easeOut)),
      );

      Future.delayed(Duration(milliseconds: delays[i]), () {
        if (mounted) ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    for (final c in _cardCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final h = constraints.maxHeight;

      final configs = [
        _PolaroidConfig(
          left: -0.04 * w, top: 0.05 * h,
          size: Size(0.50 * w, 0.50 * h),
          angle: -8,
          assetPath: widget.assetPaths[0],
          zIndex: 1,
        ),
        _PolaroidConfig(
          left: 0.52 * w, top: 0.02 * h,
          size: Size(0.46 * w, 0.44 * h),
          angle: 7,
          assetPath: widget.assetPaths[1],
          zIndex: 0,
        ),
        _PolaroidConfig(
          left: 0.12 * w, top: 0.44 * h,
          size: Size(0.58 * w, 0.54 * h),
          angle: -3,
          assetPath: widget.assetPaths[2],
          zIndex: 3,
        ),
        _PolaroidConfig(
          left: 0.62 * w, top: 0.46 * h,
          size: Size(0.37 * w, 0.40 * h),
          angle: 6,
          assetPath: widget.assetPaths[3],
          zIndex: 2,
        ),
      ];

      final sorted = List.generate(configs.length, (i) => i)
        ..sort((a, b) => configs[a].zIndex.compareTo(configs[b].zIndex));

      return Stack(
        clipBehavior: Clip.none,
        children: sorted.map((i) {
          final c = configs[i];
          return Positioned(
            left: c.left,
            top: c.top,
            child: FadeTransition(
              opacity: _cardFades[i],
              child: SlideTransition(
                position: _cardSlides[i],
                child: _buildPolaroid(c),
              ),
            ),
          );
        }).toList(),
      );
    });
  }

  Widget _buildPolaroid(_PolaroidConfig c) {
    return Transform.rotate(
      angle: c.angle * 3.14159 / 180,
      child: Container(
        width: c.size.width,
        height: c.size.height,
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.14),
              blurRadius: 20,
              spreadRadius: -2,
              offset: const Offset(2, 8),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              c.assetPath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFFE8E6E0),
                child: const Icon(
                  Icons.image_not_supported_outlined,
                  color: Color(0xFFAAAAAA),
                ),
              ),
            ),
            // Subtle warm vignette
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.08),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PolaroidConfig {
  final double left, top;
  final Size size;
  final double angle;
  final String assetPath;
  final int zIndex;

  const _PolaroidConfig({
    required this.left,
    required this.top,
    required this.size,
    required this.angle,
    required this.assetPath,
    required this.zIndex,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Dot indicator
// ─────────────────────────────────────────────────────────────────────────────
class _Dot extends StatelessWidget {
  final bool active;
  const _Dot({required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: active ? 28 : 8,
      height: 5,
      decoration: BoxDecoration(
        color: active ? AppColors.primary : const Color(0xFFCCCCCC),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}