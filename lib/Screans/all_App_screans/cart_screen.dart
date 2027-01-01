import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/all_App_screans/checkout_screen.dart';
import 'package:flutter_application_1/core/Widget/app_bar_settings_actions.dart';
import 'package:flutter_application_1/core/Widget/main_navigation_bar.dart';
import 'package:flutter_application_1/core/helpers/app_strings.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CartScreen extends StatefulWidget {
  final bool showBottomNavigationBar;

  const CartScreen({super.key, this.showBottomNavigationBar = false});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  Color get _primaryColor => Theme.of(context).colorScheme.primary;
  Color get _primaryLightColor =>
      Theme.of(context).brightness == Brightness.dark
      ? Theme.of(context).colorScheme.surfaceContainerHighest
      : const Color(0xFFF3F0FA);
  Color get _backgroundColor => Theme.of(context).colorScheme.surface;
  Color get _fieldFillColor =>
      Theme.of(context).colorScheme.surfaceContainerLow;
  Color get _borderColor => Theme.of(context).dividerColor;
  Color get _textColor => Theme.of(context).colorScheme.onSurface;
  Color get _subtitleColor => Theme.of(context).colorScheme.onSurfaceVariant;
  static const Color _dangerColor = Color(0xFFEF5A56);
  static const Color _successColor = Color(0xFF1E8E4E);

  final TextEditingController _promoController = TextEditingController();

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  String _formatPrice(double value) {
    return value == value.roundToDouble()
        ? '\$${value.toStringAsFixed(0)}'
        : '\$${value.toStringAsFixed(2)}';
  }

  Widget _buildCover(String coverUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 56,
        height: 76,
        color: _primaryLightColor,
        child: coverUrl.isNotEmpty
            ? Image.network(
                coverUrl,
                width: 56,
                height: 76,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(
                  Icons.menu_book_rounded,
                  color: _primaryColor,
                  size: 26,
                ),
              )
            : Icon(Icons.menu_book_rounded, color: _primaryColor, size: 26),
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: isBold ? 'Open Sans' : 'Roboto',
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
              fontSize: isBold ? 16 : 14,
              color: isBold ? _textColor : _subtitleColor,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontFamily: 'Open Sans',
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              fontSize: isBold ? 17 : 14,
              color: valueColor ?? (isBold ? _primaryColor : _textColor),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: onSurface,
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? BackButton(color: Theme.of(context).colorScheme.onSurface)
            : null,
        title: Text(
          strings.text('My Cart'),
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: onSurface,
          ),
        ),
        actions: const [AppBarSettingsActions()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: Theme.of(context).dividerColor,
          ),
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<CartCubit, CartState>(
          builder: (context, state) {
            if (state.items.isEmpty) {
              final colors = Theme.of(context).colorScheme;
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 64,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        strings.text('Your cart is empty'),
                        style: TextStyle(
                          fontFamily: 'Open Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        strings.text(
                          'Browse books and tap "Add to Cart" to start shopping.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 14,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final discountLabel =
                state.discountPercent == state.discountPercent.roundToDouble()
                ? '${state.discountPercent.toInt()}%'
                : '${state.discountPercent.toStringAsFixed(1)}%';

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          ...state.items.map((item) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _backgroundColor,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _borderColor),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildCover(item.coverUrl),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.title.isNotEmpty
                                                      ? item.title
                                                      : 'Untitled Book',
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontFamily: 'Open Sans',
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                    color: _textColor,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Remove item',
                                                visualDensity:
                                                    VisualDensity.compact,
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                                icon: Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: _dangerColor,
                                                  size: 20,
                                                ),
                                                onPressed: () {
                                                  context
                                                      .read<CartCubit>()
                                                      .removeItem(item.bookId);
                                                },
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _formatPrice(item.price),
                                            style: TextStyle(
                                              fontFamily: 'Open Sans',
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                              color: _primaryColor,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              _QuantityButton(
                                                icon: Icons.remove,
                                                onPressed: () {
                                                  context
                                                      .read<CartCubit>()
                                                      .decrementQuantity(
                                                        item.bookId,
                                                      );
                                                },
                                              ),
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                    ),
                                                child: Text(
                                                  '${item.quantity}',
                                                  style: TextStyle(
                                                    fontFamily: 'Open Sans',
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15,
                                                    color: _textColor,
                                                  ),
                                                ),
                                              ),
                                              _QuantityButton(
                                                icon: Icons.add,
                                                onPressed: () {
                                                  final error = context
                                                      .read<CartCubit>()
                                                      .incrementQuantity(
                                                        item.bookId,
                                                      );
                                                  if (error != null) {
                                                    ScaffoldMessenger.of(
                                                        context,
                                                      )
                                                      ..hideCurrentSnackBar()
                                                      ..showSnackBar(
                                                        SnackBar(
                                                          content: Text(error),
                                                          backgroundColor:
                                                              _dangerColor,
                                                        ),
                                                      );
                                                  }
                                                },
                                              ),
                                              const Spacer(),
                                              Text(
                                                'Stock: ${item.stock}',
                                                style: TextStyle(
                                                  fontFamily: 'Roboto',
                                                  fontSize: 11,
                                                  color: _subtitleColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _fieldFillColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _borderColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Promo Code',
                                  style: TextStyle(
                                    fontFamily: 'Open Sans',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: _textColor,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _promoController,
                                        textCapitalization:
                                            TextCapitalization.characters,
                                        enabled: !state.isApplyingPromo,
                                        decoration: InputDecoration(
                                          hintText: 'Enter promo code',
                                          hintStyle: TextStyle(
                                            fontFamily: 'Roboto',
                                            fontSize: 14,
                                            color: _subtitleColor,
                                          ),
                                          filled: true,
                                          fillColor: _backgroundColor,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 10,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: BorderSide(
                                              color: _borderColor,
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: BorderSide(
                                              color: _borderColor,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: BorderSide(
                                              color: _primaryColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    SizedBox(
                                      height: 44,
                                      child: ElevatedButton(
                                        onPressed: state.isApplyingPromo
                                            ? null
                                            : () {
                                                FocusScope.of(context)
                                                    .unfocus();
                                                context
                                                    .read<CartCubit>()
                                                    .applyPromoCode(
                                                      _promoController.text,
                                                    );
                                              },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _primaryColor,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                        ),
                                        child: state.isApplyingPromo
                                            ? SizedBox(
                                                height: 18,
                                                width: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onPrimary,
                                                      strokeWidth: 2,
                                                    ),
                                              )
                                            : Text(
                                                'Apply',
                                                style: TextStyle(
                                                  fontFamily: 'Open Sans',
                                                  fontWeight: FontWeight.w600,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onPrimary,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (state.discountCode.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 16,
                                        color: _successColor,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          state.promoMessage ??
                                              'Applied: ${state.discountCode} ($discountLabel off)',
                                          style: TextStyle(
                                            fontFamily: 'Roboto',
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: _successColor,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          _promoController.clear();
                                          context
                                              .read<CartCubit>()
                                              .removePromoCode();
                                        },
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(
                                          'Remove',
                                          style: TextStyle(
                                            fontFamily: 'Roboto',
                                            fontSize: 12,
                                            color: _dangerColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else if (state.promoError != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    state.promoError!,
                                    style: TextStyle(
                                      fontFamily: 'Roboto',
                                      fontSize: 12,
                                      color: _dangerColor,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      decoration: BoxDecoration(
                        color: _backgroundColor,
                        border: Border(top: BorderSide(color: _borderColor)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildSummaryRow(
                            'Subtotal',
                            _formatPrice(state.subtotal),
                          ),
                          const SizedBox(height: 8),
                          _buildSummaryRow(
                            state.discountCode.isNotEmpty
                                ? 'Discount ($discountLabel)'
                                : 'Discount',
                            state.discountAmount > 0
                                ? '-${_formatPrice(state.discountAmount)}'
                                : _formatPrice(0),
                            valueColor: state.discountAmount > 0
                                ? _successColor
                                : _subtitleColor,
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: _borderColor),
                          ),
                          _buildSummaryRow(
                            'Total',
                            _formatPrice(state.totalPrice),
                            isBold: true,
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 48,
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const CheckoutScreen(
                                      showBottomNavigationBar: true,
                                    ),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(48),
                                ),
                              ),
                              child: Text(
                                'Proceed to Checkout',
                                style: TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: widget.showBottomNavigationBar
          ? const MainNavigationBar(currentIndex: 2)
          : null,
    );
  }
}

class _QuantityButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _QuantityButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: const Color(0xFFF3F0FA),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: const Color(0xFF54408C)),
      ),
    );
  }
}
