import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/all_App_screans/book_details_screen.dart';
import 'package:flutter_application_1/core/Widget/category_item_card.dart';

class CategoryScrean extends StatefulWidget {
  const CategoryScrean({super.key});

  @override
  State<CategoryScrean> createState() => _CategoryScreanState();
}

class _CategoryScreanState extends State<CategoryScrean> {
  String _selectedCategory = 'All';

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
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFFFFFF),
      appBar: AppBar(
        backgroundColor: Color(0xFFFFFFFF),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () {},
          icon: Icon(Icons.search, color: Color(0xFF121212), size: 24),
        ),
        title: Text(
          "Category",
          style: TextStyle(
            fontFamily: 'OpenSans',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            height: 1.40,
            color: Color(0xFF121212),
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: Icon(Icons.notifications, color: Color(0xFF121212), size: 24),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.0),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('books').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF54408C)),
              );
            }

            if (snapshot.hasError) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 48,
                        color: Color(0xFFA6A6A6),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Could not load books. Please try again.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 14,
                          color: Color(0xFF666666),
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
              final aMs =
                  aTime is Timestamp ? aTime.millisecondsSinceEpoch : 0;
              final bMs =
                  bTime is Timestamp ? bTime.millisecondsSinceEpoch : 0;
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
              ...dynamicCategories.toList()..sort(),
            ];

            final String activeCategory = categories.contains(_selectedCategory)
                ? _selectedCategory
                : 'All';

            final filteredDocs = activeCategory == 'All'
                ? docs
                : docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>? ?? {};
                    final cat = (data['category'] as String? ?? '').trim();
                    return cat == activeCategory;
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
                      final bool isSelected = category == activeCategory;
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
                                      ? const Color(0xFF121212)
                                      : const Color(0xFFA6A6A6),
                                ),
                              ),
                              if (isSelected) ...[
                                const SizedBox(height: 3),
                                Container(
                                  height: 2,
                                  width: 15,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF54408C),
                                    borderRadius: BorderRadius.circular(2),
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
                Expanded(
                  child: filteredDocs.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.menu_book_outlined,
                                  size: 48,
                                  color: Color(0xFFA6A6A6),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  docs.isEmpty
                                      ? 'No books available yet.'
                                      : 'No books found in "$activeCategory".',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Roboto',
                                    fontSize: 14,
                                    color: Color(0xFF666666),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount: filteredDocs.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 20),
                          itemBuilder: (context, index) {
                            final doc = filteredDocs[index];
                            final data =
                                doc.data() as Map<String, dynamic>? ?? {};
                            final title =
                                (data['title'] as String? ?? '').trim();
                            final author =
                                (data['author'] as String? ?? '').trim();
                            final category =
                                (data['category'] as String? ?? '').trim();
                            final description =
                                (data['description'] as String? ?? '').trim();
                            final coverUrl =
                                (data['coverUrl'] as String? ?? '').trim();
                            final price = _parseDouble(data['price']);
                            final stock = _parseInt(data['stock']);

                            return CategoryItemCard(
                              imageUrl: coverUrl,
                              nameBook:
                                  title.isNotEmpty ? title : 'Untitled Book',
                              author: author,
                              pricBook: _formatPrice(price),
                              bookId: doc.id,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => BookDetailsScreen(
                                      bookId: doc.id,
                                      title: title,
                                      author: author,
                                      price: price,
                                      category: category,
                                      description: description,
                                      stock: stock,
                                      coverUrl: coverUrl,
                                    ),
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
    );
  }
}
