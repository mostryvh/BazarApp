import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/all_App_screans/cart_screen.dart';
import 'package:flutter_application_1/core/Widget/animated_cart_badge.dart';
import 'package:flutter_application_1/core/Widget/book_reviews_section.dart';
import 'package:flutter_application_1/core/Widget/main_navigation_bar.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BookDetailsScreen extends StatelessWidget {
  final String bookId;
  final String title;
  final String author;
  final double price;
  final String category;
  final String description;
  final int stock;
  final String coverUrl;
  final String heroTag;
  final int activeTabIndex;

  const BookDetailsScreen({
    super.key,
    this.bookId = '',
    required this.title,
    required this.author,
    required this.price,
    this.category = '',
    this.description = '',
    this.stock = 0,
    this.coverUrl = '',
    this.heroTag = '',
    this.activeTabIndex = 0,
  });

  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);
  static const Color _dangerColor = Color(0xFFEF5A56);
  static const Color _inStockBgColor = Color(0xFFE8F7EE);
  static const Color _inStockTextColor = Color(0xFF1E8E4E);

  String _formatPrice(double value) {
    return value == value.roundToDouble()
        ? '\$${value.toStringAsFixed(0)}'
        : '\$${value.toStringAsFixed(2)}';
  }

  Widget _buildCover() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 190,
        height: 260,
        color: _primaryLightColor,
        child: coverUrl.isNotEmpty
            ? Image.network(
                coverUrl,
                width: 190,
                height: 260,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.menu_book_rounded,
                  color: _primaryColor,
                  size: 64,
                ),
              )
            : const Icon(
                Icons.menu_book_rounded,
                color: _primaryColor,
                size: 64,
              ),
      ),
    );
  }

  Widget _buildHeroCover() {
    final cover = _buildCover();
    return heroTag.isEmpty ? cover : Hero(tag: heroTag, child: cover);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bool isOutOfStock = stock <= 0;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: colors.onSurface,
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? BackButton(color: Theme.of(context).colorScheme.onSurface)
            : null,
        title: Text(
          'Book Details',
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: colors.onSurface,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Cart',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const CartScreen(showBottomNavigationBar: true),
                ),
              );
            },
            icon: BlocBuilder<CartCubit, CartState>(
              builder: (context, state) {
                return AnimatedCartBadge(
                  itemCount: state.totalItems,
                  icon: Icons.shopping_cart_outlined,
                  backgroundColor: _primaryColor,
                );
              },
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _borderColor),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: _buildHeroCover()),
                  const SizedBox(height: 24),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final titleWidget = Text(
                        title.isNotEmpty ? title : 'Untitled Book',
                        style: const TextStyle(
                          fontFamily: 'Open Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 22,
                          color: _textColor,
                        ),
                      );
                      final priceWidget = Text(
                        _formatPrice(price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Open Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 22,
                          color: _primaryColor,
                        ),
                      );

                      if (constraints.maxWidth < 400) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            titleWidget,
                            const SizedBox(height: 4),
                            priceWidget,
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: titleWidget),
                          const SizedBox(width: 12),
                          priceWidget,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: author.isEmpty
                        ? null
                        : () => Navigator.pushNamed(
                            context,
                            AppRoutes.authorDetails,
                            arguments: {
                              'authorName': author,
                              'activeTabIndex': activeTabIndex,
                            },
                          ),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Text(
                        author.isNotEmpty ? 'by $author' : 'Unknown Author',
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w500,
                          fontSize: 15,
                          color: author.isNotEmpty
                              ? _primaryColor
                              : _subtitleColor,
                          decoration: author.isNotEmpty
                              ? TextDecoration.underline
                              : TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (category.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _primaryLightColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            category,
                            style: const TextStyle(
                              fontFamily: 'Roboto',
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                              color: _primaryColor,
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isOutOfStock
                              ? _dangerColor.withValues(alpha: 0.1)
                              : _inStockBgColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isOutOfStock
                                  ? Icons.remove_circle_outline_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 14,
                              color: isOutOfStock
                                  ? _dangerColor
                                  : _inStockTextColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isOutOfStock
                                  ? 'Out of stock'
                                  : 'In stock ($stock available)',
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: isOutOfStock
                                    ? _dangerColor
                                    : _inStockTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Divider(color: _borderColor, thickness: 1),
                  const SizedBox(height: 16),
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontFamily: 'Open Sans',
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: _textColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description.isNotEmpty
                        ? description
                        : 'No description available.',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 14,
                      height: 1.6,
                      color: description.isNotEmpty
                          ? const Color(0xFF444444)
                          : _subtitleColor,
                    ),
                  ),
                  const SizedBox(height: 28),
                  BookReviewsSection(bookId: bookId),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: _borderColor)),
              ),
              child: SizedBox(
                height: 48,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isOutOfStock
                      ? null
                      : () {
                          final error = context.read<CartCubit>().addItem(
                            bookId: bookId,
                            title: title.isNotEmpty ? title : 'Untitled Book',
                            price: price,
                            stock: stock,
                            coverUrl: coverUrl,
                          );
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(error ?? 'Added to cart'),
                                backgroundColor: error != null
                                    ? _dangerColor
                                    : _primaryColor,
                              ),
                            );
                        },
                  icon: Icon(
                    isOutOfStock
                        ? Icons.remove_shopping_cart_outlined
                        : Icons.add_shopping_cart_rounded,
                    color: colors.onPrimary,
                  ),
                  label: Text(
                    isOutOfStock ? 'Out of stock' : 'Add to Cart',
                    style: TextStyle(
                      fontFamily: 'Open Sans',
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: colors.onPrimary,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    disabledBackgroundColor: const Color(0xFFD0C9E2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(48),
                    ),
                  ),
                ),
              ),
            ),
          ),
          MainNavigationBar(currentIndex: activeTabIndex),
        ],
      ),
    );
  }
}
