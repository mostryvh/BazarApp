import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/Widget/animated_cart_badge.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/helpers/app_strings.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_state.dart';
import 'package:flutter_application_1/cubit/main_navigation_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MainNavigationBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTabSelected;

  const MainNavigationBar({
    super.key,
    required this.currentIndex,
    this.onTabSelected,
  });

  void _selectTab(BuildContext context, int index) {
    final selectTab = onTabSelected;
    if (selectTab != null) {
      selectTab(index);
      return;
    }

    context.read<MainNavigationCubit>().selectTab(index);

    final navigator = Navigator.of(context, rootNavigator: true);
    var mainRouteFound = false;
    navigator.popUntil((route) {
      if (route.settings.name == AppRoutes.main) {
        mainRouteFound = true;
        return true;
      }
      return route.isFirst;
    });

    if (!mainRouteFound) {
      navigator.pushReplacementNamed(AppRoutes.main);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;

    return BottomNavigationBar(
      currentIndex: currentIndex,
      type: BottomNavigationBarType.fixed,
      showSelectedLabels: true,
      showUnselectedLabels: false,
      selectedItemColor: colors.primary,
      unselectedItemColor: colors.onSurfaceVariant,
      onTap: (index) => _selectTab(context, index),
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
            builder: (context, state) => AnimatedCartBadge(
              itemCount: state.totalItems,
              icon: Icons.shopping_cart_outlined,
              backgroundColor: colors.primary,
            ),
          ),
          activeIcon: BlocBuilder<CartCubit, CartState>(
            builder: (context, state) => AnimatedCartBadge(
              itemCount: state.totalItems,
              icon: Icons.shopping_cart,
              backgroundColor: colors.primary,
            ),
          ),
          label: strings.text('Cart'),
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.person),
          label: strings.text('Profile'),
        ),
      ],
    );
  }
}
