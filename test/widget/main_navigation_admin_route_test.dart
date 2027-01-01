import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/all_App_screans/main_screan.dart';
import 'package:flutter_application_1/core/Widget/main_navigation_bar.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_application_1/cubit/main_navigation_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'tab taps in Main above the admin route never pop back to the dashboard',
    (tester) async {
      final navigationCubit = MainNavigationCubit();
      final cartCubit = CartCubit();
      final observer = _CountingNavigatorObserver();
      addTearDown(navigationCubit.close);
      addTearDown(cartCubit.close);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: navigationCubit),
            BlocProvider.value(value: cartCubit),
          ],
          child: MaterialApp(
            initialRoute: AppRoutes.adminDashboard,
            navigatorObservers: [observer],
            routes: {
              AppRoutes.adminDashboard: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.main),
                    child: const Text('View as User'),
                  ),
                ),
              ),
              AppRoutes.main: (_) => MainScrean(tabScreens: _tabScreens()),
              'test-subpage': (_) => Scaffold(
                body: const Center(child: Text('Subpage')),
                bottomNavigationBar: const MainNavigationBar(currentIndex: 0),
              ),
            },
          ),
        ),
      );

      await tester.tap(find.text('View as User'));
      await tester.pumpAndSettle();
      observer.reset();

      const tabs = [
        (Icons.home, 'Home tab'),
        (Icons.category, 'Category tab'),
        (Icons.shopping_cart_outlined, 'Cart tab'),
        (Icons.person, 'Profile tab'),
      ];
      for (var index = 0; index < tabs.length; index++) {
        await tester.tap(find.byIcon(tabs[index].$1).first);
        await tester.pumpAndSettle();

        expect(navigationCubit.state, index);
        expect(find.text(tabs[index].$2), findsOneWidget);
        expect(find.text('View as User'), findsNothing);
        expect(observer.popCount, 0);
        expect(observer.pushCount, 0);
      }

      await tester.tap(find.byIcon(Icons.home).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open subpage'));
      await tester.pumpAndSettle();
      observer.reset();

      await tester.tap(find.byIcon(Icons.category).first);
      await tester.pumpAndSettle();

      expect(navigationCubit.state, 1);
      expect(find.text('Category tab'), findsOneWidget);
      expect(find.text('Subpage'), findsNothing);
      expect(observer.popCount, 1);
      expect(observer.pushCount, 0);
    },
  );

  testWidgets('a subpage replaces an unnamed root when Main is absent', (
    tester,
  ) async {
    final navigationCubit = MainNavigationCubit();
    final cartCubit = CartCubit();
    addTearDown(navigationCubit.close);
    addTearDown(cartCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: navigationCubit),
          BlocProvider.value(value: cartCubit),
        ],
        child: MaterialApp(
          routes: {
            AppRoutes.main: (_) => MainScrean(tabScreens: _tabScreens()),
          },
          home: const Scaffold(
            body: Center(child: Text('Unnamed root')),
            bottomNavigationBar: MainNavigationBar(currentIndex: 0),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.category).first);
    await tester.pumpAndSettle();

    expect(navigationCubit.state, 1);
    expect(find.text('Category tab'), findsOneWidget);
    expect(find.text('Unnamed root'), findsNothing);
  });
}

List<Widget> _tabScreens() {
  const labels = ['Home tab', 'Category tab', 'Cart tab', 'Profile tab'];
  return List<Widget>.generate(
    labels.length,
    (index) => Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(labels[index]),
            if (index == 0)
              Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.pushNamed(context, 'test-subpage'),
                  child: const Text('Open subpage'),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _CountingNavigatorObserver extends NavigatorObserver {
  int pushCount = 0;
  int popCount = 0;

  void reset() {
    pushCount = 0;
    popCount = 0;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushCount++;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    popCount++;
  }
}
