import 'package:flutter/material.dart';
import "package:flutter_application_1/Screans/all_App_screans/cart_screen.dart";
import "package:flutter_application_1/Screans/all_App_screans/category_screan.dart";
import 'package:flutter_application_1/Screans/profileScrean/profile_screan.dart';
import 'package:flutter_application_1/core/Widget/main_navigation_bar.dart';
import 'package:flutter_application_1/cubit/main_navigation_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'home_screan.dart';

class MainScrean extends StatefulWidget {
  final List<Widget>? tabScreens;

  const MainScrean({super.key, this.tabScreens})
    : assert(tabScreens == null || tabScreens.length == 4);

  @override
  State<MainScrean> createState() => _MainScreanState();
}

class _MainScreanState extends State<MainScrean> {
  late final List<Widget> screens =
      widget.tabScreens ??
      [HomeScreen(), CategoryScrean(), CartScreen(), ProfileScrean()];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MainNavigationCubit, int>(
      builder: (context, currentIndex) => Scaffold(
        body: screens[currentIndex],
        bottomNavigationBar: MainNavigationBar(
          currentIndex: currentIndex,
          onTabSelected: (index) =>
              context.read<MainNavigationCubit>().selectTab(index),
        ),
      ),
    );
  }
}
