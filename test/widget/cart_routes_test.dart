import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/all_App_screans/book_details_screen.dart';
import 'package:flutter_application_1/Screans/all_App_screans/cart_screen.dart';
import 'package:flutter_application_1/core/Widget/book_card_home.dart';
import 'package:flutter_application_1/core/Widget/special_offer_card_home.dart';
import 'package:flutter_application_1/core/helpers/app_theme.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CartScreen renders the empty state without exceptions', (
    tester,
  ) async {
    final cubit = CartCubit();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await cubit.close();
    });

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final width in [360.0, 1280.0]) {
        await tester.binding.setSurfaceSize(Size(width, 800));
        await tester.pumpWidget(
          BlocProvider.value(
            value: cubit,
            child: MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              home: const CartScreen(),
            ),
          ),
        );

        expect(find.text('Your cart is empty'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('CartScreen renders cart items without exceptions', (
    tester,
  ) async {
    final cubit = CartCubit();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await cubit.close();
    });
    cubit.addItem(bookId: 'book-1', title: 'Test Book', price: 20, stock: 2);

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final width in [360.0, 1280.0]) {
        await tester.binding.setSurfaceSize(Size(width, 800));
        await tester.pumpWidget(
          BlocProvider.value(
            value: cubit,
            child: MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              home: const CartScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Test Book'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('BookDetailsScreen fits small phones and wide web viewports', (
    tester,
  ) async {
    final cubit = CartCubit();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await cubit.close();
    });

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final width in [360.0, 1280.0]) {
        await tester.binding.setSurfaceSize(Size(width, 800));
        await tester.pumpWidget(
          BlocProvider.value(
            value: cubit,
            child: MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              home: const BookDetailsScreen(
                title: 'A Long Book Title That Must Wrap Without Overflow',
                author: 'Example Author',
                price: 29.99,
                stock: 3,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Add to Cart'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('Home book and offer cards fit mobile and web content widths', (
    tester,
  ) async {
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final width in [360.0, 1280.0]) {
        await tester.binding.setSurfaceSize(Size(width, 800));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            home: Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    children: [
                      SpecialOffer(
                        title: 'A Long Featured Book Title',
                        discount: 'Discount 25%',
                        onOrderNow: () {},
                      ),
                      const BookCard(
                        title: 'Featured Book',
                        author: 'Example Author',
                        price: '\$29',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Order Now'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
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
