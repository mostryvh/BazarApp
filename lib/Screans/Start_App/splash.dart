import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/navigation_helper.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _logoScale = Tween<double>(begin: 0.72, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );
    _logoFade = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );
    final titleAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.2, 1, curve: Curves.easeOutCubic),
    );
    _titleFade = titleAnimation;
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(titleAnimation);
    _animationController.forward();
    goNext();
  }

  void goNext() async {
    await Future.delayed(const Duration(milliseconds: 1750));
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
            colors: [Color(0xFF54408C), Color(0xFF7664A6)],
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: _logoFade,
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: Image.asset(
                        'assets/images/Vector (1).png',
                        width: 82,
                        height: 62,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FadeTransition(
                    opacity: _titleFade,
                    child: SlideTransition(
                      position: _titleSlide,
                      child: const Text(
                        'BazarApp',
                        style: TextStyle(
                          fontFamily: 'Open Sans',
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
