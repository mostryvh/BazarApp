import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/helpers/navigation_helper.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final List<Animation<double>> _pageFlips;
  late final Animation<double> _brandMovement;
  late final List<Animation<double>> _letterMotions;
  late final List<Animation<double>> _letterFades;
  late final Animation<double> _appFade;

  static const _brandLetters = ['B', 'a', 'z', 'a', 'r'];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _pageFlips = List.generate(
      4,
      (index) => CurvedAnimation(
        parent: _animationController,
        curve: Interval(
          index * 0.08,
          0.20 + index * 0.08,
          curve: Curves.easeInOutCubic,
        ),
      ),
    );
    _brandMovement = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.44, 0.70, curve: Curves.easeInOutCubic),
    );
    _letterMotions = List.generate(
      _brandLetters.length,
      (index) => CurvedAnimation(
        parent: _animationController,
        curve: Interval(
          0.70 + index * 0.06,
          0.82 + index * 0.045,
          curve: Curves.easeOutBack,
        ),
      ),
    );
    _letterFades = List.generate(
      _brandLetters.length,
      (index) => CurvedAnimation(
        parent: _animationController,
        curve: Interval(
          0.70 + index * 0.06,
          0.82 + index * 0.045,
          curve: Curves.easeOutCubic,
        ),
      ),
    );
    _appFade = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.94, 1, curve: Curves.easeOutCubic),
    );
    _animationController.forward();
    goNext();
  }

  void goNext() async {
    await Future.delayed(const Duration(milliseconds: 2700));
    if (!mounted) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      final done = SharedPrefsHelper.getData(key: "ondoardingDone");
      if (done == "true") {
        NavigationHelper.goToAndReplace(context, AppRoutes.login);
        return;
      }

      NavigationHelper.goToAndReplace(context, AppRoutes.onboarding1);
      return;
    }

    User activeUser = user;
    try {
      await user.reload();
      activeUser = FirebaseAuth.instance.currentUser ?? user;
    } catch (_) {
      // Safe fallback when offline
    }

    final isPasswordProvider = activeUser.providerData.any(
      (info) => info.providerId == 'password',
    );
    if (isPasswordProvider && !activeUser.emailVerified) {
      if (!mounted) return;
      NavigationHelper.goToAndReplace(context, AppRoutes.login);
      return;
    }

    String role = SharedPrefsHelper.getData(key: 'userRole') ?? 'user';
    List<String>? fetchedPermissions;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(activeUser.uid)
          .get();
      final data = doc.data();
      final fetchedRole = data?['role'] as String?;
      if (fetchedRole != null && fetchedRole.isNotEmpty) {
        role = fetchedRole;
      }
      final rawPerms = data?['permissions'];
      fetchedPermissions = rawPerms is List
          ? rawPerms.map((e) => e.toString()).toList()
          : <String>[];
    } catch (_) {
      // Safe fallback to cached userRole if Firestore/network fails
    }

    if (!mounted) return;

    final isAdminPanelRole =
        role == 'super_admin' || role == 'admin' || role == 'staff';

    SharedPrefsHelper.saveData(key: 'userRole', value: role);
    if (isAdminPanelRole) {
      if (fetchedPermissions != null) {
        SharedPrefsHelper.saveData(
          key: 'userPermissions',
          value: jsonEncode(fetchedPermissions),
        );
      }
      NavigationHelper.goToAndReplace(context, AppRoutes.adminDashboard);
      return;
    }

    NavigationHelper.goToAndReplace(context, AppRoutes.main);
  }

  Widget _buildWord(double fontSize) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < _brandLetters.length; index++)
          FadeTransition(
            opacity: _letterFades[index],
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.55),
                end: Offset.zero,
              ).animate(_letterMotions[index]),
              child: ScaleTransition(
                scale: _letterMotions[index],
                child: Text(
                  _brandLetters[index],
                  style: TextStyle(
                    fontFamily: 'Open Sans',
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        FadeTransition(
          opacity: _appFade,
          child: Text(
            'App',
            style: TextStyle(
              fontFamily: 'Open Sans',
              fontSize: fontSize * 0.92,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF40316C), Color(0xFF54408C), Color(0xFF7664A6)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              bottom: -95,
              left: -45,
              right: -45,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.13,
                  child: Image.asset(
                    'assets/images/Vector.png',
                    height: 340,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final availableWidth = constraints.maxWidth;
                    final baseBookWidth = availableWidth < 380
                        ? availableWidth * 0.66
                        : 260.0;
                    final fontSize = availableWidth < 350 ? 27.0 : 31.0;

                    return AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        final movement = _brandMovement.value;
                        final bookScale = 1 - movement * 0.57;
                        final bookWidth = baseBookWidth * bookScale;
                        final bookHeight = bookWidth * 0.68;
                        final pageProgress = _pageFlips
                            .map((animation) => animation.value)
                            .toList(growable: false);

                        return Semantics(
                          label: 'BazarApp',
                          child: ExcludeSemantics(
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: bookWidth,
                                    height: bookHeight,
                                    child: CustomPaint(
                                      key: const ValueKey(
                                        'splash-page-flip-book',
                                      ),
                                      painter: _BookPageFlipPainter(
                                        pageProgress,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: movement * 10),
                                  ClipRect(
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: movement,
                                      child: Opacity(
                                        opacity: movement,
                                        child: _buildWord(fontSize),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookPageFlipPainter extends CustomPainter {
  const _BookPageFlipPainter(this.pageProgress);

  final List<double> pageProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final spineX = size.width / 2;
    final top = size.height * 0.12;
    final bottom = size.height * 0.88;
    final pageWidth = size.width * 0.37;
    final lineColor = const Color(0x3354408C);
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = math.max(0.8, size.width * 0.005).toDouble();

    final leftPage = _pagePath(
      spineX: spineX,
      pageWidth: pageWidth,
      top: top,
      bottom: bottom,
      isLeft: true,
    );
    final rightPage = _pagePath(
      spineX: spineX,
      pageWidth: pageWidth,
      top: top,
      bottom: bottom,
      isLeft: false,
    );
    final paperPaint = Paint()..color = const Color(0xFFFFFCFF);
    canvas.drawShadow(leftPage, const Color(0x44000000), 5, true);
    canvas.drawShadow(rightPage, const Color(0x44000000), 5, true);
    canvas.drawPath(leftPage, paperPaint);
    canvas.drawPath(rightPage, paperPaint);
    _drawPageLines(canvas, linePaint, spineX, pageWidth, top, bottom, true);
    _drawPageLines(canvas, linePaint, spineX, pageWidth, top, bottom, false);

    final pageOrder = List<int>.generate(pageProgress.length, (index) => index)
      ..sort((first, second) {
        return pageProgress[first].compareTo(pageProgress[second]);
      });
    for (final index in pageOrder) {
      _drawTurningPage(
        canvas,
        size,
        spineX,
        pageWidth,
        top,
        bottom,
        pageProgress[index],
        index,
      );
    }

    final spinePaint = Paint()
      ..color = const Color(0xFFBBAED6)
      ..strokeWidth = math.max(1.4, size.width * 0.012).toDouble()
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(spineX, top + 1),
      Offset(spineX, bottom - 1),
      spinePaint,
    );
  }

  Path _pagePath({
    required double spineX,
    required double pageWidth,
    required double top,
    required double bottom,
    required bool isLeft,
  }) {
    final direction = isLeft ? -1.0 : 1.0;
    return Path()
      ..moveTo(spineX, top)
      ..quadraticBezierTo(
        spineX + direction * pageWidth * 0.58,
        top + 3,
        spineX + direction * pageWidth,
        top + 10,
      )
      ..lineTo(spineX + direction * pageWidth, bottom - 10)
      ..quadraticBezierTo(
        spineX + direction * pageWidth * 0.58,
        bottom - 3,
        spineX,
        bottom,
      )
      ..close();
  }

  void _drawPageLines(
    Canvas canvas,
    Paint paint,
    double spineX,
    double pageWidth,
    double top,
    double bottom,
    bool isLeft,
  ) {
    final direction = isLeft ? -1.0 : 1.0;
    for (var line = 1; line <= 4; line++) {
      final y = top + (bottom - top) * (line / 5);
      canvas.drawLine(
        Offset(spineX + direction * 7, y),
        Offset(spineX + direction * pageWidth * 0.78, y + (line - 2) * 0.5),
        paint,
      );
    }
  }

  void _drawTurningPage(
    Canvas canvas,
    Size size,
    double spineX,
    double pageWidth,
    double top,
    double bottom,
    double progress,
    int pageIndex,
  ) {
    final angle = math.pi * (1 - progress);
    final projection = math.cos(angle) * pageWidth;
    final curve = math.sin(angle);
    final edgeX = spineX + projection;
    final curveX = spineX + projection * 0.5 + curve * pageWidth * 0.16;
    final curveDepth = curve * size.height * 0.09;
    final page = Path()
      ..moveTo(spineX, top)
      ..quadraticBezierTo(
        curveX,
        top + curveDepth * 0.55,
        edgeX,
        top + curveDepth * 0.24,
      )
      ..lineTo(edgeX, bottom - curveDepth * 0.24)
      ..quadraticBezierTo(curveX, bottom - curveDepth * 0.55, spineX, bottom)
      ..close();

    final shades = [
      const Color(0xFFFFFCFF),
      const Color(0xFFF9F6FF),
      const Color(0xFFF4F0FC),
      const Color(0xFFEFEAF8),
    ];
    final fill = Paint()..color = shades[pageIndex % shades.length];
    canvas.drawShadow(page, const Color(0x33000000), 2, true);
    canvas.drawPath(page, fill);

    canvas.save();
    canvas.clipPath(page);
    final linePaint = Paint()
      ..color = const Color(0x3354408C)
      ..strokeWidth = math.max(0.8, size.width * 0.005).toDouble();
    for (var line = 1; line <= 4; line++) {
      final y = top + (bottom - top) * (line / 5);
      canvas.drawLine(
        Offset(spineX + projection * 0.08, y),
        Offset(edgeX - projection * 0.08, y + curveDepth * 0.12),
        linePaint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BookPageFlipPainter oldDelegate) => true;
}
