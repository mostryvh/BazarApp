import 'package:flutter/material.dart';
import "package:flutter_application_1/Screans/all_App_screans/cart_screen.dart";
import "package:flutter_application_1/Screans/all_App_screans/category_screan.dart";
import 'package:flutter_application_1/Screans/profileScrean/profile_screan.dart';
import 'package:flutter_application_1/core/helpers/app_strings.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'home_screan.dart';

class MainScrean extends StatefulWidget {
  const MainScrean({super.key});

  @override
  State<MainScrean> createState() => _MainScreanState();
}

class _MainScreanState extends State<MainScrean> {
  int currentIndex = 0;
  List<Widget> screens = [
    HomeScreen(),
    CategoryScrean(),
    CartScreen(),
    ProfileScrean(),
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      body: screens[currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        showSelectedLabels: true,
        showUnselectedLabels: false,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant,
        currentIndex: currentIndex,
        type: BottomNavigationBarType.fixed,

        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },

        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: strings.text('Home'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.category),
            label: strings.text('Category'),
          ),
          BottomNavigationBarItem(
            icon: BlocBuilder<CartCubit, CartState>(
              builder: (context, state) {
                return Badge(
                  isLabelVisible: state.totalItems > 0,
                  backgroundColor: const Color(0xFF54408C),
                  label: Text('${state.totalItems}'),
                  child: const Icon(Icons.shopping_cart_outlined),
                );
              },
            ),
            activeIcon: BlocBuilder<CartCubit, CartState>(
              builder: (context, state) {
                return Badge(
                  isLabelVisible: state.totalItems > 0,
                  backgroundColor: const Color(0xFF54408C),
                  label: Text('${state.totalItems}'),
                  child: const Icon(Icons.shopping_cart),
                );
              },
            ),
            label: strings.text('Cart'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person),
            label: strings.text('Profile'),
          ),
        ],
      ),
    );
  }
}
