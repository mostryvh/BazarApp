import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/helpers/navigation_helper.dart';
import 'package:flutter_application_1/Screans/all_App_screans/book_details_screen.dart';
import 'package:flutter_application_1/core/Widget/section_header_home.dart';
import 'package:flutter_application_1/core/Widget/book_card_home.dart';
import 'package:flutter_application_1/core/Widget/best_vendors_home.dart';
import 'package:flutter_application_1/core/Widget/authors_card_home.dart';
import 'package:flutter_application_1/core/Widget/special_offer_card_home.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentOfferIndex = 0;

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
    final num percent =
        value is num ? value : (num.tryParse(value?.toString() ?? '') ?? 0);
    final label = percent == percent.roundToDouble()
        ? '${percent.toInt()}%'
        : '${percent.toStringAsFixed(1)}%';
    return 'Discount $label';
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
          "Home",
          style: TextStyle(
            fontFamily: 'OpenSans',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Color(0xFF121212),
          ),
        ),
        actions: [
          Builder(
            builder: (context) {
              final user = FirebaseAuth.instance.currentUser;
              if (user == null) {
                return IconButton(
                  onPressed: () {
                    NavigationHelper.goTo(context, AppRoutes.notifications);
                  },
                  icon: const Icon(
                    Icons.notifications,
                    color: Color(0xFF121212),
                    size: 24,
                  ),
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
                    tooltip: 'Notifications',
                    onPressed: () {
                      NavigationHelper.goTo(context, AppRoutes.notifications);
                    },
                    icon: Badge(
                      isLabelVisible: unreadCount > 0,
                      backgroundColor: const Color(0xFF54408C),
                      label: Text('$unreadCount'),
                      child: const Icon(
                        Icons.notifications,
                        color: Color(0xFF121212),
                        size: 24,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),

      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(left: 24, top: 16, bottom: 16, right: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('offers')
                    .where('isActive', isEqualTo: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const SizedBox(
                      height: 146,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF54408C),
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return _buildStateBox(
                      height: 146,
                      message: 'Could not load offers. Please try again.',
                      icon: Icons.error_outline_rounded,
                    );
                  }

                  final docs = _sortByCreatedAtDesc(snapshot.data?.docs ?? []);
                  if (docs.isEmpty) {
                    return _buildStateBox(
                      height: 146,
                      message: 'No active offers right now.',
                      icon: Icons.local_offer_outlined,
                    );
                  }

                  final int safeIndex =
                      _currentOfferIndex >= docs.length ? 0 : _currentOfferIndex;

                  return Column(
                    children: [
                      SizedBox(
                        height: 146,
                        child: PageView.builder(
                          itemCount: docs.length,
                          onPageChanged: (index) {
                            setState(() => _currentOfferIndex = index);
                          },
                          itemBuilder: (context, index) {
                            final data =
                                docs[index].data() as Map<String, dynamic>? ??
                                    {};
                            final title = (data['title'] as String? ?? '').trim();
                            final imageUrl =
                                (data['imageUrl'] as String? ?? '').trim();
                            return SpecialOffer(
                              title: title.isNotEmpty ? title : 'Special Offer',
                              discount:
                                  _formatDiscount(data['discountPercent']),
                              imageUrl: imageUrl,
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(docs.length, (index) {
                          final isSelected = index == safeIndex;
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Icon(
                              Icons.circle,
                              size: isSelected ? 8 : 5,
                              color: isSelected
                                  ? const Color(0xFF54408C)
                                  : const Color(0xFFE8E8E8),
                            ),
                          );
                        }),
                      ),
                    ],
                  );
                },
              ),
              SizedBox(height: 16),
              SectionHeader(title: "Top of Week", onSeeAll: () {}),
              SizedBox(height: 14),

              SizedBox(
                height: 258,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('books')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF54408C),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return _buildStateBox(
                        height: 220,
                        message: 'Could not load books. Please try again.',
                        icon: Icons.error_outline_rounded,
                      );
                    }

                    final docs = _sortByCreatedAtDesc(snapshot.data?.docs ?? []);
                    if (docs.isEmpty) {
                      return _buildStateBox(
                        height: 220,
                        message: 'No books available yet.',
                        icon: Icons.menu_book_outlined,
                      );
                    }

                    return ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final data =
                            doc.data() as Map<String, dynamic>? ?? {};
                        final title = (data['title'] as String? ?? '').trim();
                        final author = (data['author'] as String? ?? '').trim();
                        final category =
                            (data['category'] as String? ?? '').trim();
                        final description =
                            (data['description'] as String? ?? '').trim();
                        final coverUrl =
                            (data['coverUrl'] as String? ?? '').trim();
                        final price = _parseDouble(data['price']);
                        final stock = _parseInt(data['stock']);

                        return BookCard(
                          imageUrl: coverUrl,
                          title: title.isNotEmpty ? title : 'Untitled Book',
                          author: author,
                          price: _formatPrice(price),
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
                    );
                  },
                ),
              ),

              SectionHeader(title: "Best Vendors", onSeeAll: () {}),

              SizedBox(height: 16),

              SizedBox(
                height: 80,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      BestVendors(imagePath: 'assets/images/bestvondar1.png'),
                      SizedBox(width: 8),
                      BestVendors(imagePath: 'assets/images/bestvondar2.png'),
                      SizedBox(width: 8),
                      BestVendors(imagePath: 'assets/images/bestvondar3.png'),
                      SizedBox(width: 8),
                      BestVendors(imagePath: 'assets/images/bestvondar4.png'),
                      SizedBox(width: 8),
                      BestVendors(imagePath: 'assets/images/bestvondar2.png'),
                      SizedBox(width: 8),
                      BestVendors(imagePath: 'assets/images/bestvondar3.png'),
                      SizedBox(width: 8),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 20),

              SectionHeader(title: "Authors", onSeeAll: () {}),
              SizedBox(height: 30),
              SizedBox(
                height: 170,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('authors')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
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
                        message: 'Could not load authors. Please try again.',
                        icon: Icons.error_outline_rounded,
                      );
                    }

                    final docs = _sortByCreatedAtDesc(snapshot.data?.docs ?? []);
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
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final data =
                            docs[index].data() as Map<String, dynamic>? ?? {};
                        final name = (data['name'] as String? ?? '').trim();
                        final bio = (data['bio'] as String? ?? '').trim();
                        final photoUrl =
                            (data['photoUrl'] as String? ?? '').trim();
                        return Authors(
                          photoUrl: photoUrl,
                          authorName: name.isNotEmpty ? name : 'Author',
                          authorClassification:
                              bio.isNotEmpty ? bio : 'Author',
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
    );

    // Bottom Navigation Bar

    //
  }
}
