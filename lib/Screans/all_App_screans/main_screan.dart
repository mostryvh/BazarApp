import 'package:flutter/material.dart';
import "package:flutter_application_1/Screans/all_App_screans/cart_screen.dart";
import "package:flutter_application_1/Screans/all_App_screans/category_screan.dart";
import 'package:flutter_application_1/Screans/profileScrean/profile_screan.dart';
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
    return Scaffold(
      body: screens[currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        showSelectedLabels: true,
        showUnselectedLabels: false,
        selectedItemColor: Color(0xFF54408C),
        currentIndex: currentIndex,
        type: BottomNavigationBarType.fixed,

        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },

        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          const BottomNavigationBarItem(
            icon: Icon(Icons.category),
            label: "Category",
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
            label: "Cart",
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: "Profile",
          ),
        ],
      ),
    );
  }
}
