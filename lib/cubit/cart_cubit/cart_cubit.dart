import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CartCubit extends Cubit<CartState> {
  CartCubit() : super(const CartState());

  /// Adds a book to the cart.
  /// Returns `null` on success, or an error message if it cannot be added.
  String? addItem({
    required String bookId,
    required String title,
    required double price,
    required int stock,
    String coverUrl = '',
  }) {
    if (bookId.isEmpty) {
      return 'Could not add this book to the cart.';
    }
    if (stock <= 0) {
      return 'This book is currently out of stock.';
    }

    final updated = List<CartItem>.from(state.items);
    final existingIndex = updated.indexWhere((item) => item.bookId == bookId);

    if (existingIndex != -1) {
      final existing = updated[existingIndex];
      if (existing.quantity >= stock) {
        return 'Maximum available stock ($stock) reached.';
      }
      updated[existingIndex] = existing.copyWith(
        quantity: existing.quantity + 1,
        stock: stock,
        price: price,
        title: title,
        coverUrl: coverUrl,
      );
    } else {
      updated.add(
        CartItem(
          bookId: bookId,
          title: title,
          price: price,
          quantity: 1,
          stock: stock,
          coverUrl: coverUrl,
        ),
      );
    }

    emit(state.copyWith(items: updated, clearPromoFeedback: true));
    return null;
  }

  /// Increments item quantity if stock allows.
  /// Returns `null` on success, or an error message if stock limit is reached.
  String? incrementQuantity(String bookId) {
    final updated = List<CartItem>.from(state.items);
    final index = updated.indexWhere((item) => item.bookId == bookId);
    if (index == -1) return null;

    final item = updated[index];
    if (item.quantity >= item.stock) {
      return 'Only ${item.stock} available in stock.';
    }

    updated[index] = item.copyWith(quantity: item.quantity + 1);
    emit(state.copyWith(items: updated));
    return null;
  }

  void decrementQuantity(String bookId) {
    final updated = List<CartItem>.from(state.items);
    final index = updated.indexWhere((item) => item.bookId == bookId);
    if (index == -1) return;

    final item = updated[index];
    if (item.quantity <= 1) {
      updated.removeAt(index);
    } else {
      updated[index] = item.copyWith(quantity: item.quantity - 1);
    }

    if (updated.isEmpty) {
      emit(const CartState());
      return;
    }
    emit(state.copyWith(items: updated));
  }

  void removeItem(String bookId) {
    final updated = state.items.where((item) => item.bookId != bookId).toList();
    if (updated.isEmpty) {
      emit(const CartState());
      return;
    }
    emit(state.copyWith(items: updated));
  }

  Future<void> applyPromoCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      emit(
        state.copyWith(
          isApplyingPromo: false,
          promoError: 'Please enter a promo code.',
          promoMessage: null,
        ),
      );
      return;
    }

    emit(state.copyWith(isApplyingPromo: true, clearPromoFeedback: true));

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('offers')
          .where('isActive', isEqualTo: true)
          .get();

      QueryDocumentSnapshot? matchedDoc;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final offerCode = (data['code'] as String? ?? '').trim().toUpperCase();
        if (offerCode.isNotEmpty && offerCode == code) {
          matchedDoc = doc;
          break;
        }
      }

      if (matchedDoc == null) {
        emit(
          state.copyWith(
            isApplyingPromo: false,
            discountCode: '',
            discountPercent: 0,
            promoError: 'Invalid or expired promo code.',
            promoMessage: null,
          ),
        );
        return;
      }

      final data = matchedDoc.data() as Map<String, dynamic>? ?? {};
      final rawPercent = data['discountPercent'];
      final double percent = rawPercent is num
          ? rawPercent.toDouble()
          : (double.tryParse(rawPercent?.toString() ?? '') ?? 0);

      if (percent <= 0 || percent > 100) {
        emit(
          state.copyWith(
            isApplyingPromo: false,
            discountCode: '',
            discountPercent: 0,
            promoError: 'This promo code is not valid.',
            promoMessage: null,
          ),
        );
        return;
      }

      final label = percent == percent.roundToDouble()
          ? '${percent.toInt()}%'
          : '${percent.toStringAsFixed(1)}%';

      emit(
        state.copyWith(
          isApplyingPromo: false,
          discountCode: code,
          discountPercent: percent,
          promoMessage: 'Promo code "$code" applied ($label off)!',
          promoError: null,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isApplyingPromo: false,
          promoError: 'Could not verify promo code. Please try again.',
          promoMessage: null,
        ),
      );
    }
  }

  void removePromoCode() {
    emit(
      state.copyWith(
        discountCode: '',
        discountPercent: 0,
        clearPromoFeedback: true,
      ),
    );
  }

  void clearCart() {
    emit(const CartState());
  }
}
