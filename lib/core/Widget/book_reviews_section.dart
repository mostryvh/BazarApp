import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/book_rating_aggregate.dart';

class BookReviewsSection extends StatefulWidget {
  final String bookId;

  const BookReviewsSection({super.key, required this.bookId});

  @override
  State<BookReviewsSection> createState() => _BookReviewsSectionState();
}

class _BookReviewsSectionState extends State<BookReviewsSection> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFF777777);

  final TextEditingController _commentController = TextEditingController();
  int _selectedRating = 5;
  bool _isSaving = false;
  bool _hasEditedForm = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.bookId.trim().isNotEmpty) {
      unawaited(_loadExistingReview());
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  int _parseRating(dynamic value) {
    final parsed = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '');
    return parsed != null && parsed >= 1 && parsed <= 5 ? parsed : 0;
  }

  double _parseAverage(dynamic value) {
    final parsed = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    return parsed != null && parsed.isFinite ? parsed : 0;
  }

  int _parseCount(dynamic value) {
    final parsed = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '');
    return parsed != null && parsed > 0 ? parsed : 0;
  }

  Future<void> _loadExistingReview() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('books')
          .doc(widget.bookId)
          .collection('reviews')
          .doc(user.uid)
          .get();
      if (!mounted || _hasEditedForm || !snapshot.exists) return;
      final data = snapshot.data() ?? {};
      final rating = _parseRating(data['rating']);
      setState(() {
        if (rating > 0) _selectedRating = rating;
        _commentController.text = data['comment']?.toString() ?? '';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load your previous review: $error';
      });
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? const Color(0xFFEF5A56) : _primaryColor,
        ),
      );
  }

  Future<void> _saveReview() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showMessage('Sign in to add a review.', isError: true);
      return;
    }
    if (widget.bookId.trim().isEmpty) {
      _showMessage('This book cannot be reviewed right now.', isError: true);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final firestore = FirebaseFirestore.instance;
    final bookRef = firestore.collection('books').doc(widget.bookId);
    final reviewRef = bookRef.collection('reviews').doc(user.uid);
    final rating = _selectedRating;
    final comment = _commentController.text.trim();

    try {
      await firestore.runTransaction((transaction) async {
        final bookSnapshot = await transaction.get(bookRef);
        final reviewSnapshot = await transaction.get(reviewRef);
        if (!bookSnapshot.exists) {
          throw StateError('This book is no longer available.');
        }

        final bookData = bookSnapshot.data() ?? <String, dynamic>{};
        final previousReview = reviewSnapshot.data();
        final aggregate = BookRatingAggregate.updated(
          currentAverage: _parseAverage(bookData['averageRating']),
          currentCount: _parseCount(bookData['reviewsCount']),
          newRating: rating,
          previousRating: _parseRating(previousReview?['rating']) == 0
              ? null
              : _parseRating(previousReview?['rating']),
        );

        transaction.set(reviewRef, {
          'userId': user.uid,
          'customerName': user.displayName?.trim() ?? '',
          'customerEmail': user.email?.trim() ?? '',
          'rating': rating,
          'comment': comment,
          'createdAt':
              previousReview?['createdAt'] ?? FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        transaction.set(bookRef, {
          'averageRating': aggregate.averageRating,
          'reviewsCount': aggregate.reviewsCount,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });

      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage('Your review has been saved.');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Could not save your review. Please try again.';
      });
      debugPrint('Book review save failed: $error');
    }
  }

  Widget _buildStars(int rating, {double size = 16}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (index) => Icon(
          index < rating ? Icons.star_rounded : Icons.star_border_rounded,
          size: size,
          color: const Color(0xFFFFB400),
        ),
      ),
    );
  }

  Widget _buildReviewForm() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF9F9F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borderColor),
        ),
        child: const Text(
          'Sign in to rate and review this book.',
          style: TextStyle(color: _subtitleColor),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F9F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your rating',
            style: TextStyle(
              fontFamily: 'Open Sans',
              fontWeight: FontWeight.w600,
              color: _textColor,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: List.generate(
              5,
              (index) => IconButton(
                tooltip: 'Rate ${index + 1} stars',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
                onPressed: _isSaving
                    ? null
                    : () {
                        setState(() {
                          _selectedRating = index + 1;
                          _hasEditedForm = true;
                        });
                      },
                icon: Icon(
                  index < _selectedRating
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: const Color(0xFFFFB400),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _commentController,
            minLines: 2,
            maxLines: 4,
            enabled: !_isSaving,
            onChanged: (_) => _hasEditedForm = true,
            decoration: InputDecoration(
              hintText: 'Add a comment (optional)',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _borderColor),
              ),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: const TextStyle(
                fontFamily: 'Roboto',
                fontSize: 12,
                color: Color(0xFFEF5A56),
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Submit Review'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> data) {
    final name = (data['customerName']?.toString() ?? '').trim();
    final email = (data['customerEmail']?.toString() ?? '').trim();
    final comment = (data['comment']?.toString() ?? '').trim();
    final rating = _parseRating(data['rating']);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name.isNotEmpty
                      ? name
                      : (email.isNotEmpty ? email : 'Reader'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    fontWeight: FontWeight.w600,
                    color: _textColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildStars(rating, size: 14),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              comment,
              style: const TextStyle(
                fontFamily: 'Roboto',
                fontSize: 13,
                height: 1.4,
                color: _subtitleColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bookId.trim().isEmpty) {
      return const Text(
        'Reviews are unavailable for this book.',
        style: TextStyle(color: _subtitleColor),
      );
    }

    final reviewsStream = FirebaseFirestore.instance
        .collection('books')
        .doc(widget.bookId)
        .collection('reviews')
        .snapshots();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Reviews',
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: _textColor,
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: reviewsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text(
                'Could not load reviews. Please try again.',
                style: TextStyle(color: Color(0xFFEF5A56)),
              );
            }

            final docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
              snapshot.data?.docs ?? [],
            );
            var ratingTotal = 0;
            var validRatingCount = 0;
            for (final doc in docs) {
              final rating = _parseRating(doc.data()['rating']);
              if (rating == 0) continue;
              ratingTotal += rating;
              validRatingCount++;
            }
            final average = validRatingCount == 0
                ? 0.0
                : ratingTotal / validRatingCount;
            docs.sort((a, b) {
              final aTime = a.data()['createdAt'];
              final bTime = b.data()['createdAt'];
              if (aTime is Timestamp && bTime is Timestamp) {
                return bTime.compareTo(aTime);
              }
              return a.id.compareTo(b.id);
            });

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F0FA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: Color(0xFFFFB400),
                        size: 24,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        validRatingCount > 0
                            ? average.toStringAsFixed(1)
                            : 'No ratings yet',
                        style: const TextStyle(
                          fontFamily: 'Open Sans',
                          fontWeight: FontWeight.w700,
                          color: _primaryColor,
                        ),
                      ),
                      if (validRatingCount > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '($validRatingCount ${validRatingCount == 1 ? 'review' : 'reviews'})',
                          style: const TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 12,
                            color: _subtitleColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _buildReviewForm(),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) ...[
                  const SizedBox(height: 16),
                  const Center(
                    child: CircularProgressIndicator(color: _primaryColor),
                  ),
                ] else if (docs.isEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Be the first to review this book.',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 13,
                      color: _subtitleColor,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 4),
                  ...docs.map((doc) => _buildReviewCard(doc.data())),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
