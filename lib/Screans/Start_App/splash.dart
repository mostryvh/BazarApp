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

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    goNext();
  }

  void goNext() async {
    await Future.delayed(const Duration(seconds: 3));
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF54408C),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/Vector (1).png',
                  width: 60,
                  height: 44,
                ),
                Text(
                  "Bazar.",
                  style: TextStyle(
                    fontFamily: 'Robot',
                    fontSize: 31.55,
                    fontWeight: FontWeight.bold,
                    height: 1.4,
                    letterSpacing: -1.26,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            Transform.translate(
              offset: Offset(-20, 40),
              child: Image.asset(
                'assets/images/Vector.png',
                width: 700,
                height: 400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
