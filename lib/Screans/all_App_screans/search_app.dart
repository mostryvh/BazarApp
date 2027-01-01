import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/all_App_screans/book_details_screen.dart';

class SearchScreen extends StatefulWidget {
  final bool autofocus;

  const SearchScreen({super.key, this.autofocus = true});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  double _parsePrice(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  int _parseStock(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  bool _matchesSearch(Map<String, dynamic> data) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return false;

    return ['title', 'author', 'category'].any(
      (field) => (data[field]?.toString() ?? '').toLowerCase().contains(query),
    );
  }

  Widget _buildBookCover(String coverUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 58,
        height: 76,
        color: _primaryLightColor,
        child: coverUrl.isEmpty
            ? const Icon(Icons.menu_book_rounded, color: _primaryColor)
            : Image.network(
                coverUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.menu_book_rounded, color: _primaryColor),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Search',
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            color: _textColor,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _borderColor),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: TextField(
                controller: _searchController,
                autofocus: widget.autofocus,
                onChanged: (value) => setState(() => _searchQuery = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search books, authors, or categories',
                  prefixIcon: const Icon(Icons.search, color: _primaryColor),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: const Icon(Icons.close),
                        ),
                  filled: true,
                  fillColor: const Color(0xFFF9F9F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: _primaryColor,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('books')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: _primaryColor),
                    );
                  }
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Could not load books. Please try again.',
                        style: TextStyle(color: _subtitleColor),
                      ),
                    );
                  }
                  if (_searchQuery.trim().isEmpty) {
                    return const Center(
                      child: Text(
                        'Search by book title, author, or category.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _subtitleColor),
                      ),
                    );
                  }

                  final results = (snapshot.data?.docs ?? [])
                      .where((doc) => _matchesSearch(doc.data()))
                      .toList();
                  if (results.isEmpty) {
                    return const Center(
                      child: Text(
                        'No matching books found.',
                        style: TextStyle(color: _subtitleColor),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    itemCount: results.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 18, color: _borderColor),
                    itemBuilder: (context, index) {
                      final doc = results[index];
                      final data = doc.data();
                      final title =
                          (data['title'] as String? ?? '').trim().isEmpty
                          ? 'Untitled Book'
                          : (data['title'] as String).trim();
                      final author = (data['author'] as String? ?? '').trim();
                      final category = (data['category'] as String? ?? '')
                          .trim();
                      final coverUrl = (data['coverUrl'] as String? ?? '')
                          .trim();

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: _buildBookCover(coverUrl),
                        title: Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'Open Sans',
                            fontWeight: FontWeight.w600,
                            color: _textColor,
                          ),
                        ),
                        subtitle: Text(
                          [
                            if (author.isNotEmpty) author,
                            if (category.isNotEmpty) category,
                          ].join(' • '),
                          style: const TextStyle(color: _subtitleColor),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: _subtitleColor,
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BookDetailsScreen(
                                bookId: doc.id,
                                title: title,
                                author: author,
                                price: _parsePrice(data['price']),
                                category: category,
                                description:
                                    (data['description'] as String? ?? '')
                                        .trim(),
                                stock: _parseStock(data['stock']),
                                coverUrl: coverUrl,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
