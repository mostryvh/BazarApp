import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/all_App_screans/book_details_screen.dart';
import 'package:flutter_application_1/core/Widget/main_navigation_bar.dart';
import 'package:flutter_application_1/core/helpers/app_strings.dart';

class SearchScreen extends StatefulWidget {
  final bool autofocus;
  final bool showBottomNavigationBar;
  final int activeTabIndex;

  const SearchScreen({
    super.key,
    this.autofocus = true,
    this.showBottomNavigationBar = false,
    this.activeTabIndex = 0,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  Color get _primaryColor => Theme.of(context).colorScheme.primary;
  Color get _primaryLightColor =>
      Theme.of(context).brightness == Brightness.dark
      ? Theme.of(context).colorScheme.surfaceContainerHighest
      : const Color(0xFFF3F0FA);
  Color get _borderColor => Theme.of(context).dividerColor;
  Color get _textColor => Theme.of(context).colorScheme.onSurface;
  Color get _subtitleColor => Theme.of(context).colorScheme.onSurfaceVariant;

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
            ? Icon(Icons.menu_book_rounded, color: _primaryColor)
            : Image.network(
                coverUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Icon(Icons.menu_book_rounded, color: _primaryColor),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? BackButton(color: colors.onSurface)
            : null,
        title: Text(
          strings.text('Search'),
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            color: _textColor,
          ),
        ),
        bottom: PreferredSize(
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
                  prefixIcon: Icon(Icons.search, color: _primaryColor),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: Icon(
                            Icons.close,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                  filled: true,
                  fillColor: colors.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: _borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: _borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: _primaryColor, width: 1.5),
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
                    return Center(
                      child: CircularProgressIndicator(color: _primaryColor),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Could not load books. Please try again.',
                        style: TextStyle(color: _subtitleColor),
                      ),
                    );
                  }
                  if (_searchQuery.trim().isEmpty) {
                    return Center(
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
                    return Center(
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
                        Divider(height: 18, color: _borderColor),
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
                          style: TextStyle(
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
                          style: TextStyle(color: _subtitleColor),
                        ),
                        trailing: Icon(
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
                                activeTabIndex: widget.activeTabIndex,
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
      bottomNavigationBar: widget.showBottomNavigationBar
          ? MainNavigationBar(currentIndex: widget.activeTabIndex)
          : null,
    );
  }
}
