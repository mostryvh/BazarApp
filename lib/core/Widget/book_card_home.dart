import 'package:flutter/material.dart';

class BookCard extends StatelessWidget {
  final String imagePath;
  final String imageUrl;
  final String title;
  final String author;
  final String price;
  final double averageRating;
  final int reviewsCount;
  final String? heroTag;
  final VoidCallback? onTap;

  const BookCard({
    super.key,
    this.imagePath = '',
    this.imageUrl = '',
    required this.title,
    this.author = '',
    required this.price,
    this.averageRating = 0,
    this.reviewsCount = 0,
    this.heroTag,
    this.onTap,
  });

  Widget _buildCover() {
    if (imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        width: 120,
        height: 165,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildPlaceholder(),
      );
    }
    if (imagePath.isNotEmpty) {
      return Image.asset(imagePath, width: 120, height: 165, fit: BoxFit.cover);
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 120,
      height: 165,
      color: const Color(0xFFF3F0FA),
      child: const Icon(
        Icons.menu_book_rounded,
        color: Color(0xFF54408C),
        size: 36,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cover = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: _buildCover(),
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 120,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (heroTag != null && heroTag!.isNotEmpty)
              Hero(tag: heroTag!, child: cover)
            else
              cover,
            SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
            if (author.isNotEmpty) ...[
              SizedBox(height: 2),
              Text(
                author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),
            ],
            SizedBox(height: 4),
            Text(
              price,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 3),
            Row(
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: Color(0xFFFFB400),
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    reviewsCount > 0
                        ? '${averageRating.toStringAsFixed(1)} ($reviewsCount)'
                        : 'No ratings',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
