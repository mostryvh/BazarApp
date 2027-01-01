import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/Widget/book_card_home.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('book cards display ratings and a no-rating fallback', (
    tester,
  ) async {
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    for (final width in [320.0, 1280.0]) {
      await tester.binding.setSurfaceSize(Size(width, 800));
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                BookCard(
                  title: 'Rated Book',
                  price: '\$20',
                  averageRating: 4.5,
                  reviewsCount: 2,
                ),
                BookCard(title: 'New Book', price: '\$15'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('4.5 (2)'), findsOneWidget);
      expect(find.text('No ratings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
