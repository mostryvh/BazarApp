class CartItem {
  final String bookId;
  final String title;
  final double price;
  final int quantity;
  final int stock;
  final String coverUrl;

  const CartItem({
    required this.bookId,
    required this.title,
    required this.price,
    required this.quantity,
    required this.stock,
    this.coverUrl = '',
  });

  CartItem copyWith({
    String? bookId,
    String? title,
    double? price,
    int? quantity,
    int? stock,
    String? coverUrl,
  }) {
    return CartItem(
      bookId: bookId ?? this.bookId,
      title: title ?? this.title,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      stock: stock ?? this.stock,
      coverUrl: coverUrl ?? this.coverUrl,
    );
  }

  Map<String, dynamic> toOrderMap() {
    return {
      'bookId': bookId,
      'title': title,
      'price': price,
      'quantity': quantity,
      'coverUrl': coverUrl,
    };
  }
}

class CartState {
  final List<CartItem> items;
  final String discountCode;
  final double discountPercent;
  final bool isApplyingPromo;
  final String? promoMessage;
  final String? promoError;

  const CartState({
    this.items = const [],
    this.discountCode = '',
    this.discountPercent = 0,
    this.isApplyingPromo = false,
    this.promoMessage,
    this.promoError,
  });

  int get totalItems =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  double get subtotal {
    final raw = items.fold<double>(
      0,
      (sum, item) => sum + (item.price * item.quantity),
    );
    return double.parse(raw.toStringAsFixed(2));
  }

  double get discountAmount {
    if (discountPercent <= 0) return 0;
    final raw = subtotal * (discountPercent / 100);
    return double.parse(raw.toStringAsFixed(2));
  }

  double get totalPrice {
    final raw = subtotal - discountAmount;
    return double.parse((raw < 0 ? 0 : raw).toStringAsFixed(2));
  }

  CartState copyWith({
    List<CartItem>? items,
    String? discountCode,
    double? discountPercent,
    bool? isApplyingPromo,
    String? promoMessage,
    String? promoError,
    bool clearPromoFeedback = false,
  }) {
    return CartState(
      items: items ?? this.items,
      discountCode: discountCode ?? this.discountCode,
      discountPercent: discountPercent ?? this.discountPercent,
      isApplyingPromo: isApplyingPromo ?? this.isApplyingPromo,
      promoMessage:
          clearPromoFeedback ? null : (promoMessage ?? this.promoMessage),
      promoError: clearPromoFeedback ? null : (promoError ?? this.promoError),
    );
  }
}
