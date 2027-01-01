import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/Start_App/splash.dart';
import 'package:flutter_application_1/Screans/all_App_screans/book_details_screen.dart';
import 'package:flutter_application_1/core/Widget/animated_cart_badge.dart';
import 'package:flutter_application_1/core/Widget/book_card_home.dart';
import 'package:flutter_application_1/core/Widget/book_loading_shimmer.dart';
import 'package:flutter_application_1/core/helpers/app_theme.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('splash animates the book and BazarApp brand safely', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pump(const Duration(milliseconds: 2600));

    expect(find.byKey(const ValueKey('splash-page-flip-book')), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
    expect(find.text('a'), findsNWidgets(2));
    expect(find.text('z'), findsOneWidget);
    expect(find.text('r'), findsOneWidget);
    expect(find.text('App'), findsOneWidget);
    expect(find.bySemanticsLabel('BazarApp'), findsOneWidget);
    expect(find.byType(FadeTransition), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
  });

  testWidgets('book cover Hero tag matches on the details route', (
    tester,
  ) async {
    final cartCubit = CartCubit();
    addTearDown(cartCubit.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cartCubit,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: BookCard(
                heroTag: 'home-top-book-1',
                title: 'Test Book',
                price: '\$20',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BookDetailsScreen(
                        title: 'Test Book',
                        author: 'Test Author',
                        price: 20,
                        stock: 1,
                        heroTag: 'home-top-book-1',
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Test Book'));
    await tester.pumpAndSettle();

    expect(find.text('Book Details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('book shimmer renders with light and dark themes', (
    tester,
  ) async {
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: SizedBox(
              height: 320,
              child: BookLoadingShimmer(height: 300, grid: true),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(BookLoadingShimmer), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('cart badge animates when item count increases', (tester) async {
    final cartCubit = CartCubit();
    addTearDown(cartCubit.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cartCubit,
        child: MaterialApp(
          home: Scaffold(
            body: BlocBuilder<CartCubit, CartState>(
              builder: (context, state) => Center(
                child: AnimatedCartBadge(
                  itemCount: state.totalItems,
                  icon: Icons.shopping_cart,
                  backgroundColor: Color(0xFF54408C),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    cartCubit.addItem(
      bookId: 'book-1',
      title: 'Test Book',
      price: 20,
      stock: 2,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 280));

    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
