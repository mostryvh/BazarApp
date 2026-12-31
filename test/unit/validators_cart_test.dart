import 'package:flutter_application_1/core/helpers/validators.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test(
      'accepts a well-formed email and rejects malformed or empty values',
      () {
        expect(Validators.email('reader@example.com'), isNull);
        expect(Validators.email('reader.example.com'), isNotNull);
        expect(Validators.email('  '), isNotNull);
        expect(Validators.email(null), isNotNull);
      },
    );

    test('accepts a valid password and rejects short or empty values', () {
      expect(Validators.password('Bookshop1!'), isNull);
      expect(Validators.password('short'), isNotNull);
      expect(Validators.password(''), isNotNull);
      expect(Validators.password(null), isNotNull);
    });
  });

  group('CartCubit', () {
    late CartCubit cubit;

    setUp(() {
      cubit = CartCubit();
    });

    tearDown(() async {
      await cubit.close();
    });

    test('adds an item and rejects an item with no stock', () {
      expect(
        cubit.addItem(bookId: 'book-1', title: 'Book', price: 12.5, stock: 2),
        isNull,
      );
      expect(cubit.state.items.single.quantity, 1);

      expect(
        cubit.addItem(
          bookId: 'book-2',
          title: 'Unavailable',
          price: 5,
          stock: 0,
        ),
        isNotNull,
      );
      expect(cubit.state.items, hasLength(1));
    });

    test('increments and decrements quantity without exceeding stock', () {
      cubit.addItem(bookId: 'book-1', title: 'Book', price: 12.5, stock: 2);

      expect(cubit.incrementQuantity('book-1'), isNull);
      expect(cubit.state.items.single.quantity, 2);
      expect(cubit.incrementQuantity('book-1'), isNotNull);
      expect(cubit.state.items.single.quantity, 2);

      cubit.decrementQuantity('book-1');
      expect(cubit.state.items.single.quantity, 1);
      cubit.decrementQuantity('book-1');
      expect(cubit.state.items, isEmpty);
    });

    test('removes an item and calculates subtotal, discount, and total', () {
      cubit.addItem(bookId: 'book-1', title: 'First', price: 20, stock: 3);
      cubit.incrementQuantity('book-1');
      cubit.addItem(bookId: 'book-2', title: 'Second', price: 40, stock: 1);

      final discounted = cubit.state.copyWith(
        discountCode: 'SAVE25',
        discountPercent: 25,
      );
      expect(discounted.subtotal, 80);
      expect(discounted.discountAmount, 20);
      expect(discounted.totalPrice, 60);

      cubit.removeItem('book-2');
      expect(cubit.state.items.map((item) => item.bookId), ['book-1']);
    });

    test('clears the cart after checkout', () {
      cubit.addItem(bookId: 'book-1', title: 'Book', price: 12.5, stock: 2);

      cubit.clearCart();

      expect(cubit.state.items, isEmpty);
      expect(cubit.state.subtotal, 0);
      expect(cubit.state.discountAmount, 0);
      expect(cubit.state.totalPrice, 0);
    });
  });
}
