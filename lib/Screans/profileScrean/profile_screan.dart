import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/Widget/profile_option.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/helpers/custom_elevated_button.dart';
import 'package:flutter_application_1/core/helpers/navigation_helper.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';

class ProfileScrean extends StatefulWidget {
  const ProfileScrean({super.key});

  @override
  State<ProfileScrean> createState() => _ProfileScreanState();
}

class _ProfileScreanState extends State<ProfileScrean> {
  String userName = "";
  String userEmail = "";
  String photoUrl = "";
  String userRole = "user";

  bool get _isAdminPanelUser =>
      userRole == 'super_admin' ||
      userRole == 'admin' ||
      userRole == 'staff';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    // تحميل سريع من الكاش الأول
    final cachedRole = SharedPrefsHelper.getData(key: "userRole");
    setState(() {
      userName = SharedPrefsHelper.getData(key: "userName") ?? "User";
      userEmail = SharedPrefsHelper.getData(key: "userEmail") ?? "";
      photoUrl = SharedPrefsHelper.getData(key: "userPhotoUrl") ?? "";
      userRole = (cachedRole != null && cachedRole.isNotEmpty)
          ? cachedRole
          : "user";
    });

    // تحديث من Firestore
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      if (!mounted || data == null) return;

      final fetchedName = (data['name'] as String?) ?? userName;
      final fetchedEmail = (data['email'] as String?) ?? userEmail;
      final fetchedPhoto = (data['photoUrl'] as String?) ?? "";
      final fetchedRole = (data['role'] as String?) ?? userRole;

      SharedPrefsHelper.saveData(key: 'userName', value: fetchedName);
      SharedPrefsHelper.saveData(key: 'userEmail', value: fetchedEmail);
      SharedPrefsHelper.saveData(key: 'userPhotoUrl', value: fetchedPhoto);

      setState(() {
        userName = fetchedName;
        userEmail = fetchedEmail;
        photoUrl = fetchedPhoto;
        if (cachedRole == null || cachedRole.isEmpty) {
          userRole = fetchedRole;
        }
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profile"), centerTitle: true,automaticallyImplyLeading: false,),
      body: Column(
        children: [
          const Divider(color: Color(0xFFE8E8E8), thickness: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFFF3F0FA),
                  backgroundImage: photoUrl.isNotEmpty
                      ? NetworkImage(photoUrl) as ImageProvider
                      : const AssetImage('assets/images/profileImage.png'),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'OpenSans',
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          height: 1.50,
                          letterSpacing: 0.3,
                          color: Color(0xFF121212),
                        ),
                      ),
                      Text(
                        userEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'OpenSans',
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          height: 1.40,
                          color: Color(0xFFA6A6A6),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      showDragHandle: true,
                      backgroundColor: Colors.white,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                      ),
                      builder: (BuildContext sheetContext) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Logout",
                                  style: TextStyle(
                                    fontFamily: 'OpenSans',
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                    color: Color(0xFF121212),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Are you sure you want to log out of your account?",
                                  style: TextStyle(
                                    fontFamily: 'Roboto',
                                    fontWeight: FontWeight.w400,
                                    fontSize: 16,
                                    height: 1.5,
                                    color: Color(0xFF121212),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 32),
                              ElevatedButtonHelper(
                                textBottom: "Log Out",
                                onPressed: () async {
                                  await FirebaseAuth.instance.signOut();
                                  SharedPrefsHelper.removeData(key: 'userName');
                                  SharedPrefsHelper.removeData(
                                      key: 'userEmail');
                                  SharedPrefsHelper.removeData(
                                      key: 'userPhotoUrl');
                                  SharedPrefsHelper.removeData(key: 'userRole');
                                  if (!context.mounted) return;
                                  NavigationHelper.goToAndClearStack(
                                    context,
                                    AppRoutes.login,
                                  );
                                },
                              ),
                              const SizedBox(height: 14),
                              ElevatedButtonHelper(
                                textBottom: "Cancel",
                                backgroundColor: const Color(0xFFFAF9FD),
                                textColor: const Color(0xFF54408C),
                                onPressed: () {
                                  Navigator.pop(sheetContext);
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                  child: const Text(
                    "Logout",
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1.40,
                      letterSpacing: 0.3,
                      color: Color(0xFFEF5A56),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Color(0xFFE8E8E8), thickness: 1),
          ProfileOption(
            icon: Icons.person,
            title: "My Account",
            onTap: () async {
              await NavigationHelper.goTo(context, AppRoutes.myAcount);
              _loadUserData();
            },
          ),
          const SizedBox(height: 8),
          ProfileOption(
            icon: Icons.favorite,
            title: "Your Favorites",
            onTap: () {
              NavigationHelper.goTo(context, AppRoutes.favorites);
            },
          ),
          const SizedBox(height: 8),
          ProfileOption(
            icon: Icons.receipt,
            title: "Order History",
            onTap: () {
              NavigationHelper.goTo(context, AppRoutes.orderHistory);
            },
          ),
          const SizedBox(height: 8),
          ProfileOption(
            icon: Icons.chat,
            title: "Help Center",
            onTap: () {
              NavigationHelper.goTo(context, AppRoutes.helpeCenter);
            },
          ),
          const SizedBox(height: 8),
          if (_isAdminPanelUser)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Material(
                color: const Color(0xFFF3F0FA),
                borderRadius: BorderRadius.circular(12),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: const Color(0xFF54408C).withValues(alpha: 0.25),
                    ),
                  ),
                  leading: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: Color(0xFF54408C),
                  ),
                  title: const Text(
                    "Back to Admin Dashboard",
                    style: TextStyle(
                      fontFamily: 'Open Sans',
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Color(0xFF54408C),
                    ),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Color(0xFF54408C),
                  ),
                  onTap: () {
                    NavigationHelper.goToAndReplace(
                      context,
                      AppRoutes.adminDashboard,
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}