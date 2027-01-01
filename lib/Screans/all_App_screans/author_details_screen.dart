import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/Screans/all_App_screans/book_details_screen.dart';
import 'package:flutter_application_1/core/Widget/main_navigation_bar.dart';

class AuthorDetailsScreen extends StatefulWidget {
  final String? authorId;
  final String authorName;
  final int activeTabIndex;

  const AuthorDetailsScreen({
    super.key,
    this.authorId,
    this.authorName = '',
    this.activeTabIndex = 0,
  });

  @override
  State<AuthorDetailsScreen> createState() => _AuthorDetailsScreenState();
}

class _AuthorDetailsScreenState extends State<AuthorDetailsScreen> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);

  late final Future<Map<String, dynamic>> _authorFuture = _loadAuthor();

  Future<Map<String, dynamic>> _loadAuthor() async {
    final authors = FirebaseFirestore.instance.collection('authors');
    final id = widget.authorId?.trim() ?? '';
    if (id.isNotEmpty) {
      final snapshot = await authors.doc(id).get();
      if (snapshot.exists) {
        return snapshot.data() ?? <String, dynamic>{'name': widget.authorName};
      }
    }

    final name = widget.authorName.trim();
    if (name.isEmpty) return <String, dynamic>{};
    final snapshot = await authors
        .where('name', isEqualTo: name)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return <String, dynamic>{'name': name};
    return snapshot.docs.first.data();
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

  String _formatPrice(double price) {
    return price == price.roundToDouble()
        ? '\$${price.toStringAsFixed(0)}'
        : '\$${price.toStringAsFixed(2)}';
  }

  Widget _buildPhoto(String photoUrl) {
    return ClipOval(
      child: Container(
        width: 112,
        height: 112,
        color: _primaryLightColor,
        child: photoUrl.isEmpty
            ? const Icon(
                Icons.person_outline_rounded,
                color: _primaryColor,
                size: 56,
              )
            : Image.network(
                photoUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.person_outline_rounded,
                  color: _primaryColor,
                  size: 56,
                ),
              ),
      ),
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
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? BackButton(color: Theme.of(context).colorScheme.onSurface)
            : null,
        title: Text(
          'Author',
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _borderColor),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _authorFuture,
        builder: (context, authorSnapshot) {
          if (authorSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _primaryColor),
            );
          }
          if (authorSnapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load author details: ${authorSnapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _subtitleColor),
                ),
              ),
            );
          }

          final authorData = authorSnapshot.data ?? <String, dynamic>{};
          final name = (authorData['name']?.toString() ?? widget.authorName)
              .trim();
          final bio = (authorData['bio']?.toString() ?? '').trim();
          final photoUrl = (authorData['photoUrl']?.toString() ?? '').trim();
          final displayName = name.isEmpty ? 'Author' : name;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: name.isEmpty
                    ? FirebaseFirestore.instance
                          .collection('books')
                          .where('author', isEqualTo: widget.authorName)
                          .snapshots()
                    : FirebaseFirestore.instance
                          .collection('books')
                          .where('author', isEqualTo: name)
                          .snapshots(),
                builder: (context, booksSnapshot) {
                  final books = booksSnapshot.data?.docs ?? [];
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                    children: [
                      Center(child: _buildPhoto(photoUrl)),
                      const SizedBox(height: 14),
                      Text(
                        displayName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Open Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 22,
                          color: _textColor,
                        ),
                      ),
                      if (bio.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          bio,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Roboto',
                            height: 1.5,
                            fontSize: 14,
                            color: Color(0xFF555555),
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),
                      const Text(
                        'Books by this author',
                        style: TextStyle(
                          fontFamily: 'Open Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: _textColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (booksSnapshot.hasError)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'Could not load this author’s books.',
                            style: TextStyle(color: _subtitleColor),
                          ),
                        )
                      else if (booksSnapshot.connectionState ==
                              ConnectionState.waiting &&
                          !booksSnapshot.hasData)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: _primaryColor,
                            ),
                          ),
                        )
                      else if (books.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'No books are listed for this author yet.',
                            style: TextStyle(color: _subtitleColor),
                          ),
                        )
                      else
                        ...books.map((doc) {
                          final data = doc.data();
                          final title = (data['title']?.toString() ?? '')
                              .trim();
                          final author = (data['author']?.toString() ?? name)
                              .trim();
                          final category = (data['category']?.toString() ?? '')
                              .trim();
                          final cover = (data['coverUrl']?.toString() ?? '')
                              .trim();
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            elevation: 0,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: _borderColor),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(10),
                              leading: _buildBookCover(cover),
                              title: Text(
                                title.isEmpty ? 'Untitled Book' : title,
                                style: const TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w600,
                                  color: _textColor,
                                ),
                              ),
                              subtitle: Text(
                                [
                                  if (category.isNotEmpty) category,
                                  _formatPrice(_parsePrice(data['price'])),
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
                                          (data['description']?.toString() ??
                                                  '')
                                              .trim(),
                                      stock: _parseStock(data['stock']),
                                      coverUrl: cover,
                                      activeTabIndex: widget.activeTabIndex,
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        }),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: MainNavigationBar(
        currentIndex: widget.activeTabIndex,
      ),
    );
  }
}
