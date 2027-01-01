import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/Widget/admin_analytics_section.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/helpers/navigation_helper.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _backgroundColor = Color(0xFFFFFFFF);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);
  static const Color _logoutColor = Color(0xFFEF5A56);

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _role = 'user';
  List<String> _permissions = [];

  bool get _canManageBooks =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('books'));

  bool get _canManageAuthors =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('authors'));

  bool get _canManageCategories => _role == 'super_admin' || _role == 'admin';

  bool get _canManageOffers =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('offers'));

  bool get _canManageOrders =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('orders'));

  @override
  void initState() {
    super.initState();
    _role = SharedPrefsHelper.getData(key: 'userRole') ?? 'user';
    _refreshRole();
  }

  Future<void> _refreshRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      final fetchedRole = data?['role'] as String?;
      final rawPerms = data?['permissions'];
      final fetchedPerms = rawPerms is List
          ? rawPerms.map((e) => e.toString()).toList()
          : <String>[];
      if (!mounted) return;
      if (fetchedRole != null) {
        SharedPrefsHelper.saveData(key: 'userRole', value: fetchedRole);
      }
      setState(() {
        if (fetchedRole != null) _role = fetchedRole;
        _permissions = fetchedPerms;
      });
    } catch (_) {}
  }

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    SharedPrefsHelper.removeData(key: 'userName');
    SharedPrefsHelper.removeData(key: 'userEmail');
    SharedPrefsHelper.removeData(key: 'userPhotoUrl');
    SharedPrefsHelper.removeData(key: 'userRole');
    if (!context.mounted) return;
    NavigationHelper.goToAndClearStack(context, AppRoutes.login);
  }

  Widget? _buildRoleBadge() {
    String label;
    Color bgColor;
    Color textColor;
    switch (_role) {
      case 'super_admin':
        label = 'Super Admin';
        bgColor = AdminDashboardScreen._primaryColor;
        textColor = Colors.white;
        break;
      case 'admin':
        label = 'Admin';
        bgColor = AdminDashboardScreen._primaryLightColor;
        textColor = AdminDashboardScreen._primaryColor;
        break;
      case 'staff':
        label = 'Staff';
        bgColor = const Color(0xFFE8F4FD);
        textColor = const Color(0xFF1E6FA8);
        break;
      default:
        return null;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Roboto',
          fontWeight: FontWeight.w600,
          fontSize: 11,
          color: textColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleBadge = _buildRoleBadge();

    return Scaffold(
      backgroundColor: AdminDashboardScreen._backgroundColor,
      appBar: AppBar(
        backgroundColor: AdminDashboardScreen._backgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Flexible(
              child: Text(
                'Admin Dashboard',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Open Sans',
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AdminDashboardScreen._textColor,
                ),
              ),
            ),
            if (roleBadge != null) ...[const SizedBox(width: 8), roleBadge],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'View as User',
            icon: const Icon(
              Icons.storefront_outlined,
              color: AdminDashboardScreen._primaryColor,
            ),
            onPressed: () => NavigationHelper.goTo(context, AppRoutes.main),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(
              Icons.logout,
              color: AdminDashboardScreen._logoutColor,
            ),
            onPressed: () => _logout(context),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: AdminDashboardScreen._borderColor,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Overview',
                    style: TextStyle(
                      fontFamily: 'Open Sans',
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: AdminDashboardScreen._textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Live store statistics from Firestore',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.w400,
                      fontSize: 14,
                      color: AdminDashboardScreen._subtitleColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth >= 850
                          ? 4
                          : constraints.maxWidth >= 580
                          ? 3
                          : 2;
                      return GridView.count(
                        crossAxisCount: crossAxisCount,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.25,
                        children: const [
                          _StatCard(
                            title: 'Books',
                            collectionName: 'books',
                            icon: Icons.menu_book_rounded,
                          ),
                          _StatCard(
                            title: 'Authors',
                            collectionName: 'authors',
                            icon: Icons.person_outline_rounded,
                          ),
                          _StatCard(
                            title: 'Offers',
                            collectionName: 'offers',
                            icon: Icons.local_offer_outlined,
                          ),
                          _StatCard(
                            title: 'Orders',
                            collectionName: 'orders',
                            icon: Icons.receipt_long_outlined,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  const AdminAnalyticsSection(),
                  const SizedBox(height: 28),
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontFamily: 'Open Sans',
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: AdminDashboardScreen._textColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_canManageBooks) ...[
                    _QuickActionCard(
                      title: 'Manage Books',
                      subtitle: 'Add, edit, or remove books',
                      icon: Icons.library_books_outlined,
                      onTap: () =>
                          NavigationHelper.goTo(context, AppRoutes.adminBooks),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_canManageAuthors) ...[
                    _QuickActionCard(
                      title: 'Manage Authors',
                      subtitle: 'Manage author profiles',
                      icon: Icons.people_outline_rounded,
                      onTap: () => NavigationHelper.goTo(
                        context,
                        AppRoutes.adminAuthors,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_canManageCategories) ...[
                    _QuickActionCard(
                      title: 'Manage Categories',
                      subtitle: 'Add, edit, or remove book categories',
                      icon: Icons.category_outlined,
                      onTap: () => NavigationHelper.goTo(
                        context,
                        AppRoutes.adminCategories,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_canManageOffers) ...[
                    _QuickActionCard(
                      title: 'Manage Offers',
                      subtitle: 'Create and update special offers',
                      icon: Icons.discount_outlined,
                      onTap: () =>
                          NavigationHelper.goTo(context, AppRoutes.adminOffers),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_canManageOrders)
                    _QuickActionCard(
                      title: 'Manage Orders',
                      subtitle: 'Review and track customer orders',
                      icon: Icons.shopping_bag_outlined,
                      onTap: () =>
                          NavigationHelper.goTo(context, AppRoutes.adminOrders),
                    ),
                  if (_role == 'super_admin' || _role == 'admin') ...[
                    const SizedBox(height: 12),
                    _QuickActionCard(
                      title: 'Payment & Shipping Settings',
                      subtitle: 'Configure payment methods and delivery fees',
                      icon: Icons.payments_outlined,
                      onTap: () => NavigationHelper.goTo(
                        context,
                        AppRoutes.adminPaymentSettings,
                      ),
                    ),
                  ],
                  if (_role == 'super_admin') ...[
                    const SizedBox(height: 12),
                    _QuickActionCard(
                      title: 'Manage Team & Admins',
                      subtitle: 'Manage roles and staff permissions',
                      icon: Icons.admin_panel_settings_outlined,
                      onTap: () =>
                          NavigationHelper.goTo(context, AppRoutes.manageTeam),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String collectionName;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.collectionName,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminDashboardScreen._backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminDashboardScreen._borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AdminDashboardScreen._primaryLightColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: AdminDashboardScreen._primaryColor,
              size: 22,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection(collectionName)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AdminDashboardScreen._primaryColor,
                      ),
                    );
                  }
                  final int count = snapshot.hasError
                      ? 0
                      : (snapshot.data?.docs.length ?? 0);
                  return Text(
                    '$count',
                    style: const TextStyle(
                      fontFamily: 'Open Sans',
                      fontWeight: FontWeight.w700,
                      fontSize: 24,
                      color: AdminDashboardScreen._textColor,
                    ),
                  );
                },
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  color: AdminDashboardScreen._subtitleColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AdminDashboardScreen._backgroundColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AdminDashboardScreen._borderColor),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AdminDashboardScreen._primaryLightColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: AdminDashboardScreen._primaryColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: AdminDashboardScreen._textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontWeight: FontWeight.w400,
                        fontSize: 13,
                        color: AdminDashboardScreen._subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AdminDashboardScreen._subtitleColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
