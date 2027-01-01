import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/all_App_screans/cart_screen.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/helpers/app_strings.dart';
import 'package:flutter_application_1/core/helpers/navigation_helper.dart';
import 'package:flutter_application_1/core/Widget/app_bar_settings_actions.dart';
import 'package:flutter_application_1/core/Widget/main_search_bar.dart';
import 'package:flutter_application_1/Screans/all_App_screans/book_details_screen.dart';
import 'package:flutter_application_1/core/Widget/section_header_home.dart';
import 'package:flutter_application_1/core/Widget/book_card_home.dart';
import 'package:flutter_application_1/core/Widget/book_loading_shimmer.dart';
import 'package:flutter_application_1/core/Widget/authors_card_home.dart';
import 'package:flutter_application_1/core/Widget/staggered_fade_slide.dart';
import 'package:flutter_application_1/core/Widget/special_offer_card_home.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentOfferIndex = 0;
  int _discountedBookCount = 0;
  late final PageController _offerPageController;
  Timer? _offerTimer;

  @override
  void initState() {
    super.initState();
    _offerPageController = PageController();
    _offerTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted ||
          _discountedBookCount < 2 ||
          !_offerPageController.hasClients) {
        return;
      }
      final nextIndex = (_currentOfferIndex + 1) % _discountedBookCount;
      _offerPageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _offerTimer?.cancel();
    _offerPageController.dispose();
    super.dispose();
  }

  double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatPrice(double price) {
    return price == price.roundToDouble()
        ? '\$${price.toStringAsFixed(0)}'
        : '\$${price.toStringAsFixed(2)}';
  }

  String _formatDiscount(dynamic value) {
    final num percent = value is num
        ? value
        : (num.tryParse(value?.toString() ?? '') ?? 0);
    final label = percent == percent.roundToDouble()
        ? '${percent.toInt()}%'
        : '${percent.toStringAsFixed(1)}%';
    return 'Discount $label';
  }

  bool _isDiscounted(Map<String, dynamic> data) {
    final price = _parseDouble(data['price']);
    final rawDiscountPrice = data['discountPrice'];
    final discountPrice = rawDiscountPrice is num
        ? rawDiscountPrice.toDouble()
        : double.tryParse(rawDiscountPrice?.toString() ?? '');
    final discountPercent = _parseDouble(data['discountPercent']);
    return (discountPrice != null &&
            discountPrice > 0 &&
            discountPrice < price) ||
        discountPercent > 0;
  }

  double _displayPrice(Map<String, dynamic> data) {
    final price = _parseDouble(data['price']);
    final rawDiscountPrice = data['discountPrice'];
    final discountPrice = rawDiscountPrice is num
        ? rawDiscountPrice.toDouble()
        : double.tryParse(rawDiscountPrice?.toString() ?? '');
    if (discountPrice != null && discountPrice > 0 && discountPrice < price) {
      return discountPrice;
    }

    final percent = _parseDouble(data['discountPercent']);
    if (percent > 0) {
      return (price * (1 - percent / 100)).clamp(0, price).toDouble();
    }
    return price;
  }

  String _discountLabel(Map<String, dynamic> data) {
    final price = _parseDouble(data['price']);
    final rawDiscountPrice = data['discountPrice'];
    final discountPrice = rawDiscountPrice is num
        ? rawDiscountPrice.toDouble()
        : double.tryParse(rawDiscountPrice?.toString() ?? '');
    if (discountPrice != null && discountPrice > 0 && discountPrice < price) {
      return 'Now ${_formatPrice(discountPrice)}';
    }
    return _formatDiscount(data['discountPercent']);
  }

  void _openGallery(
    BuildContext context, {
    String filter = 'all',
    String? category,
  }) {
    Navigator.pushNamed(
      context,
      AppRoutes.category,
      arguments: {'filter': filter, 'category': category},
    );
  }

  void _addDiscountBookToCart(BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final stock = _parseInt(data['stock']);
    if (stock <= 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('This book is currently out of stock.'),
            backgroundColor: Color(0xFFEF5A56),
          ),
        );
      return;
    }

    final title = (data['title'] as String? ?? '').trim();
    final error = context.read<CartCubit>().addItem(
      bookId: doc.id,
      title: title.isEmpty ? 'Untitled Book' : title,
      price: _displayPrice(data),
      stock: stock,
      coverUrl: (data['coverUrl'] as String? ?? '').trim(),
    );
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: const Color(0xFFEF5A56),
          ),
        );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CartScreen(showBottomNavigationBar: true),
      ),
    );
  }

  Widget _buildDiscountCarousel(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('books').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const BookLoadingShimmer(height: 146, offer: true);
        }
        if (snapshot.hasError) {
          return _buildStateBox(
            height: 146,
            message: 'Could not load discounted books. Please try again.',
            icon: Icons.error_outline_rounded,
          );
        }

        final docs = _sortByCreatedAtDesc(snapshot.data?.docs ?? [])
            .where((doc) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              return _isDiscounted(data);
            })
            .toList();

        if (_discountedBookCount != docs.length) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _discountedBookCount = docs.length;
            if (_currentOfferIndex >= docs.length) {
              _currentOfferIndex = 0;
              if (_offerPageController.hasClients && docs.isNotEmpty) {
                _offerPageController.jumpToPage(0);
              }
            }
          });
        }

        if (docs.isEmpty) {
          return _buildStateBox(
            height: 146,
            message: 'No books on sale right now.',
            icon: Icons.local_offer_outlined,
          );
        }

        final safeIndex = _currentOfferIndex >= docs.length
            ? 0
            : _currentOfferIndex;
        return Column(
          children: [
            SizedBox(
              height: 146,
              child: PageView.builder(
                controller: _offerPageController,
                itemCount: docs.length,
                onPageChanged: (index) {
                  setState(() => _currentOfferIndex = index);
                },
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>? ?? {};
                  final title = (data['title'] as String? ?? '').trim();
                  return SpecialOffer(
                    title: title.isEmpty ? 'Book on Sale' : title,
                    discount: _discountLabel(data),
                    imageUrl: (data['coverUrl'] as String? ?? '').trim(),
                    onOrderNow: () => _addDiscountBookToCart(context, doc),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(docs.length, (index) {
                final selected = index == safeIndex;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Icon(
                    Icons.circle,
                    size: selected ? 8 : 5,
                    color: selected
                        ? const Color(0xFF54408C)
                        : const Color(0xFFE8E8E8),
                  ),
                );
              }),
            ),
            TextButton(
              onPressed: () => _openGallery(context, filter: 'discounted'),
              child: const Text(
                'كل العروض',
                style: TextStyle(
                  color: Color(0xFF54408C),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBookCard(
    BuildContext context,
    QueryDocumentSnapshot doc, {
    required String heroScope,
    required int index,
  }) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final title = (data['title'] as String? ?? '').trim();
    final author = (data['author'] as String? ?? '').trim();
    final category = (data['category'] as String? ?? '').trim();
    final description = (data['description'] as String? ?? '').trim();
    final coverUrl = (data['coverUrl'] as String? ?? '').trim();
    final heroTag = '$heroScope-${doc.id}';
    return StaggeredFadeSlide(
      key: ValueKey(heroTag),
      index: index,
      child: BookCard(
        imageUrl: coverUrl,
        heroTag: heroTag,
        title: title.isEmpty ? 'Untitled Book' : title,
        author: author,
        price: _formatPrice(_displayPrice(data)),
        averageRating: _parseDouble(data['averageRating']),
        reviewsCount: _parseInt(data['reviewsCount']),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BookDetailsScreen(
                bookId: doc.id,
                heroTag: heroTag,
                title: title,
                author: author,
                price: _parseDouble(data['price']),
                category: category,
                description: description,
                stock: _parseInt(data['stock']),
                coverUrl: coverUrl,
                activeTabIndex: 0,
              ),
            ),
          );
        },
      ),
    );
  }

  List<QueryDocumentSnapshot> _sortByCreatedAtDesc(
    List<QueryDocumentSnapshot> rawDocs,
  ) {
    final docs = List<QueryDocumentSnapshot>.from(rawDocs);
    docs.sort((a, b) {
      final aData = a.data() as Map<String, dynamic>? ?? {};
      final bData = b.data() as Map<String, dynamic>? ?? {};
      final aTime = aData['createdAt'];
      final bTime = bData['createdAt'];
      final aMs = aTime is Timestamp ? aTime.millisecondsSinceEpoch : 0;
      final bMs = bTime is Timestamp ? bTime.millisecondsSinceEpoch : 0;
      return bMs.compareTo(aMs);
    });
    return docs;
  }

  Widget _buildStateBox({
    required double height,
    required String message,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF9FD),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFF54408C), size: 28),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 13,
              color: Color(0xFF666666),
            ),
          ),
        ],
      ),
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
        elevation: 0,
        centerTitle: true,
        title: Text(
          strings.text('Home'),
          style: TextStyle(
            fontFamily: 'OpenSans',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: onSurface,
          ),
        ),
        actions: [
          const AppBarSettingsActions(),
          Builder(
            builder: (context) {
              final user = FirebaseAuth.instance.currentUser;
              if (user == null) {
                return IconButton(
                  onPressed: () {
                    NavigationHelper.goTo(context, AppRoutes.notifications);
                  },
                  icon: Icon(Icons.notifications, color: onSurface, size: 24),
                );
              }
              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .collection('notifications')
                    .snapshots(),
                builder: (context, snapshot) {
                  final docs = snapshot.data?.docs ?? [];
                  final unreadCount = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>? ?? {};
                    return data['isRead'] != true;
                  }).length;

                  return IconButton(
                    tooltip: strings.text('Notifications'),
                    onPressed: () {
                      NavigationHelper.goTo(context, AppRoutes.notifications);
                    },
                    icon: Badge(
                      isLabelVisible: unreadCount > 0,
                      backgroundColor: const Color(0xFF54408C),
                      label: Text('$unreadCount'),
                      child: Icon(
                        Icons.notifications,
                        color: onSurface,
                        size: 24,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(68),
          child: MainSearchBar(
            hint: strings.text('Search books'),
            onTap: () => Navigator.pushNamed(
              context,
              AppRoutes.search,
              arguments: const {'activeTabIndex': 0},
            ),
          ),
        ),
      ),

      body: LayoutBuilder(
        builder: (context, constraints) {
          final contentWidth = constraints.maxWidth > 1200
              ? 1200.0
              : constraints.maxWidth;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: contentWidth),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: 24,
                    top: 16,
                    bottom: 16,
                    right: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(
                        title: strings.text('Books on Sale'),
                        onSeeAll: () =>
                            _openGallery(context, filter: 'discounted'),
                      ),
                      const SizedBox(height: 12),
                      _buildDiscountCarousel(context),
                      const SizedBox(height: 12),
                      SectionHeader(
                        title: strings.text('Categories'),
                        onSeeAll: () => _openGallery(context),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 42,
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('categories')
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return const Center(
                                child: Text(
                                  'Could not load categories.',
                                  style: TextStyle(color: Color(0xFFEF5A56)),
                                ),
                              );
                            }
                            final categories =
                                (snapshot.data?.docs ?? [])
                                    .map((doc) {
                                      final data =
                                          doc.data() as Map<String, dynamic>? ??
                                          {};
                                      return (data['name'] as String? ?? '')
                                          .trim();
                                    })
                                    .where((name) => name.isNotEmpty)
                                    .toSet()
                                    .toList()
                                  ..sort(
                                    (a, b) => a.toLowerCase().compareTo(
                                      b.toLowerCase(),
                                    ),
                                  );
                            if (categories.isEmpty) {
                              return const Center(
                                child: Text(
                                  'No categories available.',
                                  style: TextStyle(color: Color(0xFFA6A6A6)),
                                ),
                              );
                            }
                            return ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: categories.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, index) {
                                final category = categories[index];
                                return ActionChip(
                                  label: Text(category),
                                  backgroundColor: const Color(0xFFF3F0FA),
                                  side: BorderSide.none,
                                  labelStyle: const TextStyle(
                                    color: Color(0xFF54408C),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  onPressed: () =>
                                      _openGallery(context, category: category),
                                );
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      SectionHeader(
                        title: strings.text('Top of Week'),
                        onSeeAll: () =>
                            _openGallery(context, filter: 'topOfWeek'),
                      ),
                      SizedBox(height: 14),

                      SizedBox(
                        height: 258,
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('books')
                              .where('isTopOfWeek', isEqualTo: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                    ConnectionState.waiting &&
                                !snapshot.hasData) {
                              return const BookLoadingShimmer(height: 240);
                            }

                            if (snapshot.hasError) {
                              return _buildStateBox(
                                height: 220,
                                message:
                                    'Could not load books. Please try again.',
                                icon: Icons.error_outline_rounded,
                              );
                            }

                            final docs = _sortByCreatedAtDesc(
                              snapshot.data?.docs ?? [],
                            );
                            if (docs.isEmpty) {
                              return _buildStateBox(
                                height: 220,
                                message: 'No top-of-week books available yet.',
                                icon: Icons.menu_book_outlined,
                              );
                            }

                            return ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: docs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                return _buildBookCard(
                                  context,
                                  docs[index],
                                  heroScope: 'home-top',
                                  index: index,
                                );
                              },
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 20),
                      SectionHeader(
                        title: strings.text('Best Vendors'),
                        onSeeAll: () =>
                            _openGallery(context, filter: 'bestVendors'),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 258,
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('books')
                              .where('isBestVendor', isEqualTo: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                    ConnectionState.waiting &&
                                !snapshot.hasData) {
                              return const BookLoadingShimmer(height: 240);
                            }
                            if (snapshot.hasError) {
                              return _buildStateBox(
                                height: 220,
                                message: 'Could not load best vendors.',
                                icon: Icons.error_outline_rounded,
                              );
                            }
                            final docs = _sortByCreatedAtDesc(
                              snapshot.data?.docs ?? [],
                            );
                            if (docs.isEmpty) {
                              return _buildStateBox(
                                height: 220,
                                message: 'No best-vendor books available yet.',
                                icon: Icons.storefront_outlined,
                              );
                            }
                            return ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: docs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) => _buildBookCard(
                                context,
                                docs[index],
                                heroScope: 'home-best',
                                index: index,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      SectionHeader(
                        title: strings.text('Authors'),
                        onSeeAll: () {},
                      ),
                      SizedBox(height: 30),
                      SizedBox(
                        height: 170,
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('authors')
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                    ConnectionState.waiting &&
                                !snapshot.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF54408C),
                                ),
                              );
                            }

                            if (snapshot.hasError) {
                              return _buildStateBox(
                                height: 150,
                                message:
                                    'Could not load authors. Please try again.',
                                icon: Icons.error_outline_rounded,
                              );
                            }

                            final docs = _sortByCreatedAtDesc(
                              snapshot.data?.docs ?? [],
                            );
                            if (docs.isEmpty) {
                              return _buildStateBox(
                                height: 150,
                                message: 'No authors available yet.',
                                icon: Icons.people_outline_rounded,
                              );
                            }

                            return ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: docs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                final doc = docs[index];
                                final data =
                                    doc.data() as Map<String, dynamic>? ?? {};
                                final name = (data['name'] as String? ?? '')
                                    .trim();
                                final bio = (data['bio'] as String? ?? '')
                                    .trim();
                                final photoUrl =
                                    (data['photoUrl'] as String? ?? '').trim();
                                return Authors(
                                  photoUrl: photoUrl,
                                  authorName: name.isNotEmpty ? name : 'Author',
                                  authorClassification: bio.isNotEmpty
                                      ? bio
                                      : 'Author',
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.authorDetails,
                                    arguments: {
                                      'authorId': doc.id,
                                      'authorName': name,
                                      'activeTabIndex': 0,
                                    },
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                      SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    // Bottom Navigation Bar

    //
  }
}
