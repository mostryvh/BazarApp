import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/profileScrean/profile_screan.dart';
import 'package:flutter_application_1/Screans/Start_App/splash.dart';
import 'package:flutter_application_1/Screans/all_App_screans/search_app.dart';
import 'package:flutter_application_1/Screans/all_App_screans/category_screan.dart';
import 'package:flutter_application_1/Screans/all_App_screans/author_details_screen.dart';
import 'package:flutter_application_1/Screans/Start_App/onboarding.dart';
import 'package:flutter_application_1/Screans/Authentication/log_in_screan.dart';
import 'package:flutter_application_1/Screans/Authentication/sign_up_screen.dart';
import 'package:flutter_application_1/Screans/Start_App/sucsses_sin.dart';
import 'package:flutter_application_1/Screans/all_App_screans/main_screan.dart';
import 'package:flutter_application_1/Screans/all_App_screans/home_screan.dart';
import 'package:flutter_application_1/Screans/profileScrean/Help_Center.dart';
import 'package:flutter_application_1/Screans/profileScrean/My_Acount.dart';
import 'package:flutter_application_1/Screans/profileScrean/Order_History.dart';
import 'package:flutter_application_1/Screans/profileScrean/Your_Favorites.dart';
import 'package:flutter_application_1/Screans/admin/admin_dashboard_screen.dart';
import 'package:flutter_application_1/Screans/admin/admin_categories_screen.dart';
import 'package:flutter_application_1/Screans/admin/manage_team_screen.dart';
import 'package:flutter_application_1/Screans/admin/admin_books_screen.dart';
import 'package:flutter_application_1/Screans/admin/admin_authors_screen.dart';
import 'package:flutter_application_1/Screans/admin/admin_offers_screen.dart';
import 'package:flutter_application_1/Screans/admin/admin_orders_screen.dart';
import 'package:flutter_application_1/Screans/admin/admin_payment_settings_screen.dart';
import 'package:flutter_application_1/Screans/all_App_screans/notifications_screen.dart';

class AppRoutes {
  static String splash = "splash";
  static String onboarding1 = "onboarding1";
  static String onboarding2 = "onboarding2";
  static String onboarding3 = "onboarding3";
  static String main = "main";
  static String home = "home";
  static String profile = "profile";
  static String login = "login";
  static String signUp = "SignUp";
  static String success = "SucssesSing";
  static String search = "search";
  static String category = "category";
  static String authorDetails = "authorDetails";
  static String myAcount = "MyAcount";
  static String favorites = "YourFavorites";
  static String orderHistory = "OrderHistory";
  static String helpeCenter = "HelpCenter";
  static String adminDashboard = "adminDashboard";
  static String manageTeam = "manageTeam";
  static String adminBooks = "adminBooks";
  static String adminCategories = "adminCategories";
  static String adminAuthors = "adminAuthors";
  static String adminOffers = "adminOffers";
  static String adminOrders = "adminOrders";
  static String adminPaymentSettings = "adminPaymentSettings";
  static String notifications = "notifications";

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      splash: (_) => SplashScreen(),
      onboarding1: (_) => OnboardingScreen(),
      onboarding2: (_) => OnboardingScreen2(),
      onboarding3: (_) => OnboardingScreen3(),
      main: (_) => MainScrean(),
      home: (_) => HomeScreen(),
      profile: (_) => ProfileScrean(),
      login: (_) => Loginscrean(),
      signUp: (_) => SignUpScreen(),
      success: (_) => SucssesSing(),
      search: (context) {
        final arguments = ModalRoute.of(context)?.settings.arguments;
        final args = arguments is Map ? arguments : const <String, dynamic>{};
        final activeTabIndex = args['activeTabIndex'] is int
            ? args['activeTabIndex'] as int
            : 0;
        return SearchScreen(
          showBottomNavigationBar: true,
          activeTabIndex: activeTabIndex,
        );
      },
      category: (context) {
        final arguments = ModalRoute.of(context)?.settings.arguments;
        final args = arguments is Map ? arguments : const <String, dynamic>{};
        return CategoryScrean(
          initialFilter: args['filter']?.toString() ?? 'all',
          initialCategory: args['category']?.toString(),
          showBottomNavigationBar: true,
        );
      },
      authorDetails: (context) {
        final arguments = ModalRoute.of(context)?.settings.arguments;
        final args = arguments is Map ? arguments : const <String, dynamic>{};
        return AuthorDetailsScreen(
          authorId: args['authorId']?.toString(),
          authorName: args['authorName']?.toString() ?? '',
          activeTabIndex: args['activeTabIndex'] is int
              ? args['activeTabIndex'] as int
              : 0,
        );
      },
      myAcount: (_) => MyAcount(),
      favorites: (_) => YourFavorites(),
      orderHistory: (_) => OrderHistory(showBottomNavigationBar: true),
      helpeCenter: (_) => HelpCenter(),
      adminDashboard: (_) => const AdminDashboardScreen(),
      manageTeam: (_) => const ManageTeamScreen(),
      adminBooks: (_) => const AdminBooksScreen(),
      adminCategories: (_) => const AdminCategoriesScreen(),
      adminAuthors: (_) => const AdminAuthorsScreen(),
      adminOffers: (_) => const AdminOffersScreen(),
      adminOrders: (_) => const AdminOrdersScreen(),
      adminPaymentSettings: (_) => const AdminPaymentSettingsScreen(),
      notifications: (_) => const NotificationsScreen(),
    };
  }
}
