import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/all_App_screans/cart_screen.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CartScreen renders the empty state without exceptions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    final cubit = CartCubit();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await cubit.close();
    });

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(home: CartScreen()),
      ),
    );

    expect(find.text('Your cart is empty'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CartScreen renders cart items without exceptions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    final cubit = CartCubit();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await cubit.close();
    });
    cubit.addItem(bookId: 'book-1', title: 'Test Book', price: 20, stock: 2);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(home: CartScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test Book'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('AppRoutes contains the expected unique route names and builders', () {
    final routes = AppRoutes.getRoutes();
    final expectedNames = <String>[
      AppRoutes.splash,
      AppRoutes.onboarding1,
      AppRoutes.onboarding2,
      AppRoutes.onboarding3,
      AppRoutes.main,
      AppRoutes.home,
      AppRoutes.profile,
      AppRoutes.login,
      AppRoutes.signUp,
      AppRoutes.success,
      AppRoutes.search,
      AppRoutes.category,
      AppRoutes.authorDetails,
      AppRoutes.myAcount,
      AppRoutes.favorites,
      AppRoutes.orderHistory,
      AppRoutes.helpeCenter,
      AppRoutes.adminDashboard,
      AppRoutes.manageTeam,
      AppRoutes.adminBooks,
      AppRoutes.adminCategories,
      AppRoutes.adminAuthors,
      AppRoutes.adminOffers,
      AppRoutes.adminOrders,
      AppRoutes.adminPaymentSettings,
      AppRoutes.notifications,
    ];

    expect(routes.keys.toSet(), containsAll(expectedNames));
    expect(routes.length, expectedNames.length);
    expect(expectedNames.toSet().length, expectedNames.length);
    final widgets = routes.values
        .map((builder) => builder(_FakeBuildContext()))
        .toList();
    expect(widgets, hasLength(expectedNames.length));
    expect(widgets, everyElement(isA<Widget>()));
  });
}

class _FakeBuildContext implements BuildContext {
  @override
  T? dependOnInheritedWidgetOfExactType<T extends InheritedWidget>({
    Object? aspect,
  }) {
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
