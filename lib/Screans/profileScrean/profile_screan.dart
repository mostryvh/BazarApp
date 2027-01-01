import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/Widget/profile_option.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/helpers/app_strings.dart';
import 'package:flutter_application_1/core/helpers/custom_elevated_button.dart';
import 'package:flutter_application_1/core/helpers/navigation_helper.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:flutter_application_1/cubit/app_settings_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
      userRole == 'super_admin' || userRole == 'admin' || userRole == 'staff';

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

  Future<void> _setDarkMode(bool enabled) async {
    try {
      await context.read<AppSettingsCubit>().setDarkMode(enabled);
    } catch (error) {
      _showSettingsError(error);
    }
  }

  Future<void> _setLanguage(String languageCode) async {
    try {
      await context.read<AppSettingsCubit>().setLanguage(languageCode);
    } catch (error) {
      _showSettingsError(error);
    }
  }

  void _showSettingsError(Object error) {
    debugPrint('Could not save app setting: $error');
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.of(context)
                .text('Could not save your setting. Please try again.'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final settings = context.watch<AppSettingsCubit>().state;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: Text(strings.text('Profile')),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Divider(color: Theme.of(context).dividerColor, thickness: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: colors.surfaceContainerHighest,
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
                          userName == 'User' ? strings.text('User') : userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'OpenSans',
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            height: 1.50,
                            letterSpacing: 0.3,
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          userEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'OpenSans',
                            fontWeight: FontWeight.w400,
                            fontSize: 14,
                            height: 1.40,
                            color: colors.onSurfaceVariant,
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
                        backgroundColor: colors.surface,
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
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    strings.text('Logout'),
                                    style: TextStyle(
                                      fontFamily: 'OpenSans',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 18,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    strings.text(
                                      'Are you sure you want to log out of your account?',
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Roboto',
                                      fontWeight: FontWeight.w400,
                                      fontSize: 16,
                                      height: 1.5,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 32),
                                ElevatedButtonHelper(
                                  textBottom: strings.text('Log Out'),
                                  backgroundColor: colors.primary,
                                  textColor: Colors.white,
                                  onPressed: () async {
                                    await FirebaseAuth.instance.signOut();
                                    SharedPrefsHelper.removeData(
                                      key: 'userName',
                                    );
                                    SharedPrefsHelper.removeData(
                                      key: 'userEmail',
                                    );
                                    SharedPrefsHelper.removeData(
                                      key: 'userPhotoUrl',
                                    );
                                    SharedPrefsHelper.removeData(
                                      key: 'userRole',
                                    );
                                    if (!context.mounted) return;
                                    NavigationHelper.goToAndClearStack(
                                      context,
                                      AppRoutes.login,
                                    );
                                  },
                                ),
                                const SizedBox(height: 14),
                                ElevatedButtonHelper(
                                  textBottom: strings.text('Cancel'),
                                  backgroundColor:
                                      colors.surfaceContainerHighest,
                                  textColor: colors.primary,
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
                    child: Text(
                      strings.text('Logout'),
                      style: const TextStyle(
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
            Divider(color: Theme.of(context).dividerColor, thickness: 1),
            ProfileOption(
              icon: Icons.person,
              title: strings.text('My Account'),
              onTap: () async {
                await NavigationHelper.goTo(context, AppRoutes.myAcount);
                _loadUserData();
              },
            ),
            const SizedBox(height: 8),
            ProfileOption(
              icon: Icons.favorite,
              title: strings.text('Your Favorites'),
              onTap: () {
                NavigationHelper.goTo(context, AppRoutes.favorites);
              },
            ),
            const SizedBox(height: 8),
            ProfileOption(
              icon: Icons.receipt,
              title: strings.text('Order History'),
              onTap: () {
                NavigationHelper.goTo(context, AppRoutes.orderHistory);
              },
            ),
            const SizedBox(height: 8),
            ProfileOption(
              icon: Icons.chat,
              title: strings.text('Help Center'),
              onTap: () {
                NavigationHelper.goTo(context, AppRoutes.helpeCenter);
              },
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.text('Settings'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Theme.of(context).dividerColor),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          leading: Icon(Icons.language, color: colors.primary),
                          title: Text(
                            strings.text('Language'),
                            style: TextStyle(color: colors.onSurface),
                          ),
                          trailing: SegmentedButton<String>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(value: 'ar', label: Text('AR')),
                              ButtonSegment(value: 'en', label: Text('EN')),
                            ],
                            selected: {settings.locale.languageCode},
                            onSelectionChanged: (selection) {
                              _setLanguage(selection.first);
                            },
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: Theme.of(context).dividerColor,
                        ),
                        SwitchListTile(
                          secondary: Icon(
                            Icons.dark_mode_outlined,
                            color: colors.primary,
                          ),
                          title: Text(
                            strings.text('Dark Mode'),
                            style: TextStyle(color: colors.onSurface),
                          ),
                          value: settings.themeMode == ThemeMode.dark,
                          activeTrackColor: colors.primary,
                          onChanged: _setDarkMode,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (_isAdminPanelUser)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                child: Material(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: colors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    leading: Icon(
                      Icons.admin_panel_settings_outlined,
                      color: colors.primary,
                    ),
                    title: Text(
                      strings.text('Back to Admin Dashboard'),
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: colors.primary,
                      ),
                    ),
                    trailing: Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: colors.primary,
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
      ),
    );
  }
}
