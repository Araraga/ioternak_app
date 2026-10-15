import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/storage_service.dart';
import 'login_page.dart';
import 'register_page.dart';

class OnboardingPage extends StatefulWidget {
  final StorageService? storageService;

  const OnboardingPage({super.key, this.storageService});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with TickerProviderStateMixin {
  late final PageController _pageController;
  double _pageOffset = 0.0;
  int _currentPage = 0;

  // Controller untuk floating bobbing bubble & scroll indicator
  late final AnimationController _bubbleController;

  // Controller untuk entrance text tiap slide
  late final AnimationController _textAnimController;

  // Controller untuk transisi interaktif sesuai jari (Slide 3 -> Login)
  late final AnimationController _exitController;
  bool _isDraggingAuth = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _pageController.addListener(() {
      if (_pageController.hasClients) {
        setState(() {
          _pageOffset = _pageController.page ?? 0.0;
        });
      }
    });

    _bubbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();

    _textAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _bubbleController.dispose();
    _textAnimController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
    });
    _textAnimController.reset();
    _textAnimController.forward();
  }

  Future<void> _navigateToAuth({bool isRegister = false}) async {
    try {
      final storage = widget.storageService ?? context.read<StorageService>();
      await storage.setOnboardingComplete();
    } catch (_) {}

    final double currentVal = _exitController.value;
    final double remaining = (1.0 - currentVal).clamp(0.0, 1.0);
    final int animDurationMs = (280 * remaining).clamp(50, 280).toInt();

    if (remaining > 0.001) {
      await _exitController.animateTo(
        1.0,
        duration: Duration(milliseconds: animDurationMs),
        curve: Curves.easeOutQuad,
      );
    }
    if (!mounted) return;
    await Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, animation, secondaryAnimation) =>
            isRegister ? const RegisterPage() : const LoginPage(),
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          if (animation.status == AnimationStatus.reverse) {
            final tween = Tween<Offset>(
              begin: const Offset(0.0, 1.0),
              end: Offset.zero,
            ).chain(CurveTween(curve: Curves.easeOutCubic));
            return SlideTransition(
              position: animation.drive(tween),
              child: child,
            );
          }
          return child;
        },
      ),
    );
    if (mounted) {
      _exitController.value = 0.0;
    }
  }

  void _handleVerticalDragStart(DragStartDetails details) {
    if (_currentPage == 2) {
      _isDraggingAuth = true;
      _exitController.stop();
    }
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details, double h) {
    if (_currentPage == 2 && _isDraggingAuth) {
      final double delta = -(details.primaryDelta ?? 0.0) / h;
      _exitController.value = (_exitController.value + delta).clamp(0.0, 1.0);
    }
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    if (_currentPage == 2 && _isDraggingAuth) {
      _isDraggingAuth = false;
      final double velocity = details.primaryVelocity ?? 0.0;
      if (_exitController.value > 0.12 || velocity < -120) {
        _navigateToAuth();
      } else {
        _exitController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    final double moundWidth = (w * 1.18) * 1.6;
    final double moundHeight = moundWidth * (695.0 / 936.0);
    final double moundTop = (h * 0.552) - (moundHeight * 0.062);

    final double s3Height = (h * 0.385) * 0.80 * 0.85;
    final double s3Width = s3Height * (1809.0 / 3000.0);
    final double s3Top = h * 0.385;

    return Scaffold(
      backgroundColor: Colors.white,
      body: AnimatedBuilder(
        animation: _exitController,
        builder: (context, _) {
          final double val = _exitController.value;

          return Stack(
            children: [
              // ── 1. ONBOARDING SLIDES ──────────────
              Transform.translate(
                offset: Offset(0, -val * h),
                child: Stack(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onVerticalDragStart: _handleVerticalDragStart,
                      onVerticalDragUpdate: (d) =>
                          _handleVerticalDragUpdate(d, h),
                      onVerticalDragEnd: _handleVerticalDragEnd,
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: _onPageChanged,
                        physics: const BouncingScrollPhysics(),
                        children: [
                          _buildSlide1(w, h),
                          _buildSlide2(w, h),
                          _buildSlide3(
                            w,
                            h,
                            moundWidth,
                            moundHeight,
                            moundTop,
                            s3Width,
                            s3Height,
                            s3Top,
                          ),
                        ],
                      ),
                    ),

                    // Continuous morphing ioPakan
                    _buildMorphingIoPakan(w, h, s3Width, s3Height, s3Top),

                    // Tombol Lewati di pojok kanan atas
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 8,
                      right: 20,
                      child: TextButton(
                        onPressed: () => _navigateToAuth(),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF64748B),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        child: Text(
                          'Lewati',
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),

                    // 3-dot pagination
                    if (_currentPage < 2)
                      Positioned(
                        bottom: 24,
                        left: 0,
                        right: 0,
                        child: _buildPaginationDots(),
                      ),
                  ],
                ),
              ),

              // ── 2. LOGIN PREVIEW (SEAMLESS FLUID CONTINUATION) ──
              Transform.translate(
                offset: Offset(0, (1.0 - val) * h),
                child: SizedBox(
                  width: w,
                  height: h,
                  child: const IgnorePointer(
                    child: LoginPage(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMorphingIoPakan(
    double w,
    double h,
    double s3Width,
    double s3Height,
    double s3Top,
  ) {
    final double phoneW = math.min(w * 0.78, h * 0.36);
    final double phoneH = phoneW;
    const double phoneBottom = 0.0;
    final double phoneLeft = (w - phoneW) / 2.0;
    final double phoneTop = h - phoneH - phoneBottom;

    final double s1BaseW = phoneW * 0.16;
    final double s1BaseH = phoneH * 0.26;
    final double s1Width = s1BaseW * 1.03;
    final double s1Height = s1BaseH * 1.03;
    final double s1Left = phoneLeft + phoneW * 0.145 - (s1BaseW * 0.03);
    final double s1Top =
        phoneTop + phoneH * 0.54 + (s1Height * 0.25) + (s1BaseH * 0.03);

    final double s2Width = math.min(w * 0.88, 400.0);
    final double s2Height = s2Width * (3000.0 / 1809.0);
    final double s2Left = -(s2Width * 0.45);
    final double s2Top = h * 0.18;

    final double s3Left = (w - s3Width) / 2.0;

    double curWidth;
    double curHeight;
    double curLeft;
    double curTop;

    if (_pageOffset <= 1.0) {
      final double t = _pageOffset.clamp(0.0, 1.0);
      curWidth = lerpDouble(s1Width, s2Width, t)!;
      curHeight = lerpDouble(s1Height, s2Height, t)!;
      curLeft = lerpDouble(s1Left, s2Left, t)!;
      curTop = lerpDouble(s1Top, s2Top, t)!;
    } else {
      final double t = (_pageOffset - 1.0).clamp(0.0, 1.0);
      curWidth = lerpDouble(s2Width, s3Width, t)!;
      curHeight = lerpDouble(s2Height, s3Height, t)!;
      curLeft = lerpDouble(s2Left, s3Left, t)!;
      curTop = lerpDouble(s2Top, s3Top, t)!;
    }

    return Positioned(
      left: curLeft,
      top: curTop,
      width: curWidth,
      height: curHeight,
      child: IgnorePointer(
        child: Image.asset(
          'assets/images/onboarding/iopakan.png',
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/props/iopakanrill.png',
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  Widget _buildSlide1(double w, double h) {
    final double phoneW = math.min(w * 0.78, h * 0.36);
    final double phoneH = phoneW;
    final double kandangW = math.min(w * 0.94, h * 0.44);
    final double kandangH = kandangW;

    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          top: MediaQuery.of(context).padding.top + math.max(32.0, h * 0.05),
          left: 24,
          right: 24,
          child: AnimatedBuilder(
            animation: _textAnimController,
            builder: (context, child) {
              final val =
                  Curves.easeOutCubic.transform(_textAnimController.value);
              return Transform.translate(
                offset: Offset(0, 20 * (1.0 - val)),
                child: Opacity(
                  opacity: val,
                  child: child,
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Semua Urusan\nKandang, Terkelola\nRapi',
                  style: GoogleFonts.poppins(
                    fontSize: 30,
                    fontWeight: FontWeight.w400,
                    color: Colors.black,
                    height: 1.15,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pantau kondisi lingkungan kandang, kelembapan, suhu,\ndan gas amonia secara presisi dari genggaman.',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w300,
                    color: const Color(0xFF475569),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),

        Positioned(
          top: h * 0.285,
          width: kandangW,
          height: kandangH,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                bottom: 12,
                width: 290,
                height: 52,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withOpacity(0.30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.25),
                        blurRadius: 28,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
              Image.asset(
                'assets/images/onboarding/kandang.png',
                fit: BoxFit.contain,
              ),
            ],
          ),
        ),

        Positioned.fill(
          child: AnimatedBuilder(
            animation: _bubbleController,
            builder: (context, _) {
              final lembap = _getBubbleOffset(1, w, h);
              final suhu = _getBubbleOffset(2, w, h);
              final uang = _getBubbleOffset(3, w, h);
              final gas = _getBubbleOffset(4, w, h);
              final hpPoint = Offset(w * 0.50, h - (phoneH * 0.50));

              return CustomPaint(
                painter: _SequentialConnectedLinesPainter(
                  phonePoint: hpPoint,
                  lembap: lembap,
                  suhu: suhu,
                  uang: uang,
                  gas: gas,
                ),
              );
            },
          ),
        ),

        Positioned(
          bottom: 0.0,
          left: (w - phoneW) / 2,
          width: phoneW,
          height: phoneH,
          child: Image.asset(
            'assets/images/onboarding/hp.png',
            fit: BoxFit.fitWidth,
            alignment: Alignment.bottomCenter,
          ),
        ),

        AnimatedBuilder(
          animation: _bubbleController,
          builder: (context, _) {
            final lembap = _getBubbleOffset(1, w, h);
            final suhu = _getBubbleOffset(2, w, h);
            final uang = _getBubbleOffset(3, w, h);
            final gas = _getBubbleOffset(4, w, h);

            return Stack(
              children: [
                Positioned(
                  left: lembap.dx - 35,
                  top: lembap.dy - 35,
                  child: _buildGlassBubble(
                    icon: Icons.water_drop_rounded,
                    bubbleSize: 70,
                    iconSize: 32,
                  ),
                ),
                Positioned(
                  left: suhu.dx - 40.5,
                  top: suhu.dy - 40.5,
                  child: _buildGlassBubble(
                    icon: Icons.thermostat_rounded,
                    bubbleSize: 81,
                    iconSize: 38,
                  ),
                ),
                Positioned(
                  left: uang.dx - 37.5,
                  top: uang.dy - 37.5,
                  child: _buildGlassBubble(
                    icon: Icons.attach_money_rounded,
                    bubbleSize: 75,
                    iconSize: 35,
                  ),
                ),
                Positioned(
                  left: gas.dx - 43.5,
                  top: gas.dy - 43.5,
                  child: _buildGlassBubble(
                    icon: Icons.local_fire_department_rounded,
                    bubbleSize: 87,
                    iconSize: 40,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSlide2(double w, double h) {
    return Stack(
      children: [
        Positioned(
          top: MediaQuery.of(context).padding.top + 165,
          left: w * 0.51,
          right: 20,
          child: AnimatedBuilder(
            animation: _textAnimController,
            builder: (context, child) {
              final val =
                  Curves.easeOutCubic.transform(_textAnimController.value);
              return Transform.translate(
                offset: Offset(18 * (1.0 - val), 0),
                child: Opacity(
                  opacity: val,
                  child: child,
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A New Era\nof Smart\nFarming',
                  style: GoogleFonts.poppins(
                    fontSize: 30,
                    fontWeight: FontWeight.w400,
                    color: Colors.black,
                    height: 1.15,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Standar baru\npengelolaan ternak kini\nhadir di IoTernak. Distribusi pakan\nterjadwal tepat waktu\ndan terkendali dalam\nsatu sentuhan.',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w300,
                    color: const Color(0xFF475569),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlide3(
    double w,
    double h,
    double moundWidth,
    double moundHeight,
    double moundTop,
    double s3Width,
    double s3Height,
    double s3Top,
  ) {
    final double chickenWidth = (w * 0.92) * 1.10;
    final double chickenHeight = chickenWidth * (123.0 / 401.0);
    final double chickenTop = (h * 0.675) - chickenHeight;

    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          top: moundTop,
          left: (w - moundWidth) / 2,
          width: moundWidth,
          height: moundHeight,
          child: Image.asset(
            'assets/images/onboarding/lingkaran.png',
            fit: BoxFit.contain,
          ),
        ),

        Positioned(
          top: s3Top + s3Height - (s3Width * 0.38),
          left: (w - (s3Width * 0.75)) / 2.0,
          width: s3Width * 0.75,
          height: s3Width * 0.75,
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.black.withOpacity(0.40),
                    Colors.black.withOpacity(0.20),
                    Colors.black.withOpacity(0.06),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.30, 0.65, 1.0],
                ),
              ),
            ),
          ),
        ),

        Positioned(
          top: chickenTop,
          left: (w - chickenWidth) / 2,
          width: chickenWidth,
          height: chickenHeight,
          child: Image.asset(
            'assets/images/onboarding/ayam.png',
            fit: BoxFit.contain,
          ),
        ),

        Positioned(
          top: h * 0.69,
          left: 24,
          right: 24,
          child: AnimatedBuilder(
            animation: _textAnimController,
            builder: (context, child) {
              final val =
                  Curves.easeOutCubic.transform(_textAnimController.value);
              return Transform.translate(
                offset: Offset(0, 20 * (1.0 - val)),
                child: Opacity(
                  opacity: val,
                  child: child,
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Otomasi Pakan\n& Monitoring Modern',
                  style: GoogleFonts.poppins(
                    fontSize: 27,
                    fontWeight: FontWeight.w400,
                    color: Colors.black,
                    height: 1.18,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Efisiensi pakan maksimal, kurangi mortalitas,\ndan tingkatkan bobot ternak bersama IoTernak.',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w300,
                    color: const Color(0xFF475569),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),

        Positioned(
          bottom: math.max(48.0, h * 0.055),
          child: AnimatedBuilder(
            animation: _bubbleController,
            builder: (context, _) {
              final double bounce =
                  math.sin(_bubbleController.value * 2 * math.pi) * 4.0;
              return Transform.translate(
                offset: Offset(0, bounce),
                child: GestureDetector(
                  onTap: () => _navigateToAuth(),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.keyboard_double_arrow_up_rounded,
                        color: Colors.black,
                        size: 32,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Geser ke atas untuk masuk',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Offset _getBubbleOffset(int index, double w, double h) {
    final t = _bubbleController.value * 2 * math.pi;
    switch (index) {
      case 1:
        final dy = math.sin(t + 3.14) * 5.0;
        return Offset(w * 0.16, h * 0.55 + dy);
      case 2:
        final dy = math.sin(t + 4.71) * 5.0;
        return Offset(w * 0.84, h * 0.56 + dy);
      case 3:
        final dy = math.sin(t + 1.57) * 5.0;
        return Offset(w * 0.82, h * 0.44 + dy);
      case 4:
        final dy = math.sin(t) * 5.0;
        return Offset(w * 0.16, h * 0.39 + dy);
      default:
        return Offset.zero;
    }
  }

  Widget _buildGlassBubble({
    required IconData icon,
    required double bubbleSize,
    required double iconSize,
  }) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
        child: Container(
          width: bubbleSize,
          height: bubbleSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.40),
                Colors.white.withOpacity(0.16),
              ],
            ),
            border: Border.all(
              color: Colors.white.withOpacity(0.90),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              icon,
              color: const Color(0xFF0F172A),
              size: iconSize,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaginationDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final bool isActive = _currentPage == i;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 4.5),
          width: isActive ? 22 : 9,
          height: 9,
          decoration: BoxDecoration(
            color: isActive ? Colors.black : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isActive ? Colors.black : const Color(0xFFCBD5E1),
              width: 1.2,
            ),
          ),
        );
      }),
    );
  }
}

class _SequentialConnectedLinesPainter extends CustomPainter {
  final Offset phonePoint;
  final Offset lembap;
  final Offset suhu;
  final Offset uang;
  final Offset gas;

  _SequentialConnectedLinesPainter({
    required this.phonePoint,
    required this.lembap,
    required this.suhu,
    required this.uang,
    required this.gas,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..color = Colors.black.withOpacity(0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0);

    final paint = Paint()
      ..color = Colors.black.withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = Colors.black.withOpacity(0.85)
      ..style = PaintingStyle.fill;

    _drawCurvedSegment(canvas, phonePoint, lembap, glowPaint);
    _drawCurvedSegment(canvas, phonePoint, lembap, paint);
    canvas.drawCircle(phonePoint, 4.0, dotPaint);

    _drawCurvedSegment(canvas, lembap, suhu, glowPaint);
    _drawCurvedSegment(canvas, lembap, suhu, paint);

    _drawCurvedSegment(canvas, suhu, uang, glowPaint);
    _drawCurvedSegment(canvas, suhu, uang, paint);

    _drawCurvedSegment(canvas, uang, gas, glowPaint);
    _drawCurvedSegment(canvas, uang, gas, paint);
  }

  void _drawCurvedSegment(Canvas canvas, Offset p1, Offset p2, Paint p) {
    final path = Path();
    path.moveTo(p1.dx, p1.dy);
    final midX = (p1.dx + p2.dx) / 2;
    final midY = (p1.dy + p2.dy) / 2;
    final controlPoint = Offset(midX, midY + (p1.dy > p2.dy ? 14 : -14));
    path.quadraticBezierTo(controlPoint.dx, controlPoint.dy, p2.dx, p2.dy);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _SequentialConnectedLinesPainter oldDelegate) =>
      true;
}
