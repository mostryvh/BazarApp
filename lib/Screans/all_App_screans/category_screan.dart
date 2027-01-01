import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/app_strings.dart';
import 'package:flutter_application_1/Screans/all_App_screans/book_details_screen.dart';
import 'package:flutter_application_1/core/Widget/book_loading_shimmer.dart';
import 'package:flutter_application_1/core/Widget/category_item_card.dart';
import 'package:flutter_application_1/core/Widget/staggered_fade_slide.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/Widget/app_bar_settings_actions.dart';
import 'package:flutter_application_1/core/Widget/main_navigation_bar.dart';
import 'package:flutter_application_1/core/Widget/main_search_bar.dart';

class CategoryScrean extends StatefulWidget {
  final String initialFilter;
  final String? initialCategory;
  final bool showBottomNavigationBar;

  const CategoryScrean({
    super.key,
    this.initialFilter = 'all',
    this.initialCategory,
    this.showBottomNavigationBar = false,
  });

  @override
  State<CategoryScrean> createState() => _CategoryScreanState();
}

class _CategoryScreanState extends State<CategoryScrean> {
  String _selectedCategory = 'All';
  late String _selectedFilter;

  @override
  void initState() {
    super.initState();
    const supportedFilters = {'all', 'topOfWeek', 'bestVendors', 'discounted'};
    _selectedFilter = supportedFilters.contains(widget.initialFilter)
        ? widget.initialFilter
        : 'all';
    final initialCategory = widget.initialCategory?.trim();
    if (initialCategory != null && initialCategory.isNotEmpty) {
      _selectedCategory = initialCategory;
    }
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

  bool _isDiscounted(Map<String, dynamic> data) {
    final price = _parseDouble(data['price']);
    final discountPrice = data['discountPrice'];
    final percent = data['discountPercent'];
    final parsedDiscountPrice = discountPrice is num
        ? discountPrice.toDouble()
        : double.tryParse(discountPrice?.toString() ?? '');
    final parsedPercent = percent is num
        ? percent.toDouble()
        : double.tryParse(percent?.toString() ?? '') ?? 0;
    return (parsedDiscountPrice != null &&
            parsedDiscountPrice > 0 &&
            parsedDiscountPrice < price) ||
        parsedPercent > 0;
  }

  String _formatPrice(double price) {
    return price == price.roundToDouble()
        ? '\$${price.toStringAsFixed(0)}'
        : '\$${price.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final onSurface = colors.onSurface;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? BackButton(color: colors.onSurface)
            : null,
        title: Text(
          strings.text('Category'),
          style: TextStyle(
            fontFamily: 'OpenSans',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            height: 1.40,
            color: onSurface,
          ),
        ),
        actions: [
          const AppBarSettingsActions(),
          IconButton(
            onPressed: () {},
            icon: Icon(Icons.notifications, color: onSurface, size: 24),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(68),
          child: MainSearchBar(
            hint: strings.text('Search books'),
            onTap: () => Navigator.pushNamed(
              context,
              AppRoutes.search,
              arguments: const {'activeTabIndex': 1},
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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('books')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const BookLoadingShimmer(height: 300, grid: true);
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                size: 48,
                                color: colors.onSurfaceVariant,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Could not load books. Please try again.',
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

                    final docs = List<QueryDocumentSnapshot>.from(
                      snapshot.data?.docs ?? [],
                    );

                    docs.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>? ?? {};
                      final bData = b.data() as Map<String, dynamic>? ?? {};
                      final aTime = aData['createdAt'];
                      final bTime = bData['createdAt'];
                      final aMs = aTime is Timestamp
                          ? aTime.millisecondsSinceEpoch
                          : 0;
                      final bMs = bTime is Timestamp
                          ? bTime.millisecondsSinceEpoch
                          : 0;
                      return bMs.compareTo(aMs);
                    });

                    final Set<String> dynamicCategories = {};
                    for (final doc in docs) {
                      final data = doc.data() as Map<String, dynamic>? ?? {};
                      final cat = (data['category'] as String? ?? '').trim();
                      if (cat.isNotEmpty) {
                        dynamicCategories.add(cat);
                      }
                    }

                    final List<String> categories = [
                      'All',
                      ...dynamicCategories.toList()..sort(
                        (a, b) => a.toLowerCase().compareTo(b.toLowerCase()),
                      ),
                    ];
                    final initialCategory = widget.initialCategory?.trim();
                    if (initialCategory != null &&
                        initialCategory.isNotEmpty &&
                        !categories.any(
                          (category) =>
                              category.toLowerCase() ==
                              initialCategory.toLowerCase(),
                        )) {
                      categories.add(initialCategory);
                    }

                    final String activeCategory = categories.firstWhere(
                      (category) =>
                          category.toLowerCase() ==
                          _selectedCategory.toLowerCase(),
                      orElse: () => 'All',
                    );

                    final filteredDocs = docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>? ?? {};
                      final bookCategory = (data['category'] as String? ?? '')
                          .trim();
                      final categoryMatches =
                          activeCategory == 'All' ||
                          bookCategory.toLowerCase() ==
                              activeCategory.toLowerCase();
                      final sectionMatches = switch (_selectedFilter) {
                        'topOfWeek' => data['isTopOfWeek'] == true,
                        'bestVendors' => data['isBestVendor'] == true,
                        'discounted' => _isDiscounted(data),
                        _ => true,
                      };
                      return categoryMatches && sectionMatches;
                    }).toList();

                    return Column(
                      children: [
                        SizedBox(
                          height: 40,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: categories.length,
                            itemBuilder: (context, index) {
                              final category = categories[index];
                              final bool isSelected =
                                  category == activeCategory;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedCategory = category;
                                  });
                                },
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 20),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        category,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: isSelected
                                              ? colors.onSurface
                                              : colors.onSurfaceVariant,
                                        ),
                                      ),
                                      if (isSelected) ...[
                                        const SizedBox(height: 3),
                                        Container(
                                          height: 2,
                                          width: 15,
                                          decoration: BoxDecoration(
                                            color: colors.primary,
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 38,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              _filterChip('All Books', 'all'),
                              _filterChip('Top of Week', 'topOfWeek'),
                              _filterChip('Best Vendors', 'bestVendors'),
                              _filterChip('On Sale', 'discounted'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: filteredDocs.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.menu_book_outlined,
                                          size: 48,
                                          color: colors.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          docs.isEmpty
                                              ? 'No books available yet.'
                                              : 'No books found in "$activeCategory".',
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
                                )
                              : LayoutBuilder(
                                  builder: (context, gridConstraints) {
                                    final width = gridConstraints.maxWidth;
                                    final crossAxisCount = width >= 1050
                                        ? 4
                                        : width >= 700
                                        ? 3
                                        : width >= 480
                                        ? 2
                                        : 1;
                                    return GridView.builder(
                                      padding: const EdgeInsets.only(
                                        bottom: 24,
                                      ),
                                      itemCount: filteredDocs.length,
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: crossAxisCount,
                                            crossAxisSpacing: 12,
                                            mainAxisSpacing: 12,
                                            mainAxisExtent: 96,
                                          ),
                                      itemBuilder: (context, index) {
                                        final doc = filteredDocs[index];
                                        final data =
                                            doc.data()
                                                as Map<String, dynamic>? ??
                                            {};
                                        final title =
                                            (data['title'] as String? ?? '')
                                                .trim();
                                        final author =
                                            (data['author'] as String? ?? '')
                                                .trim();
                                        final category =
                                            (data['category'] as String? ?? '')
                                                .trim();
                                        final description =
                                            (data['description'] as String? ??
                                                    '')
                                                .trim();
                                        final coverUrl =
                                            (data['coverUrl'] as String? ?? '')
                                                .trim();
                                        final price = _parseDouble(
                                          data['price'],
                                        );
                                        final stock = _parseInt(data['stock']);
                                        final heroTag = 'category-${doc.id}';

                                        return StaggeredFadeSlide(
                                          key: ValueKey(heroTag),
                                          index: index,
                                          child: CategoryItemCard(
                                            imageUrl: coverUrl,
                                            heroTag: heroTag,
                                            nameBook: title.isNotEmpty
                                                ? title
                                                : 'Untitled Book',
                                            author: author,
                                            pricBook: _formatPrice(price),
                                            bookId: doc.id,
                                            averageRating: _parseDouble(
                                              data['averageRating'],
                                            ),
                                            reviewsCount: _parseInt(
                                              data['reviewsCount'],
                                            ),
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      BookDetailsScreen(
                                                        bookId: doc.id,
                                                        heroTag: heroTag,
                                                        title: title,
                                                        author: author,
                                                        price: price,
                                                        category: category,
                                                        description:
                                                            description,
                                                        stock: stock,
                                                        coverUrl: coverUrl,
                                                        activeTabIndex: 1,
                                                      ),
                                                ),
                                              );
                                            },
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: widget.showBottomNavigationBar
          ? const MainNavigationBar(currentIndex: 1)
          : null,
    );
  }

  Widget _filterChip(String label, String filter) {
    final selected = _selectedFilter == filter;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: colors.surfaceContainerHighest,
        labelStyle: TextStyle(
          color: selected ? colors.primary : colors.onSurfaceVariant,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
        side: BorderSide(
          color: selected ? colors.primary : Theme.of(context).dividerColor,
        ),
        onSelected: (_) => setState(() => _selectedFilter = filter),
      ),
    );
  }
}
