import 'package:flutter/material.dart';

class BookCard extends StatelessWidget {
  final String imagePath;
  final String imageUrl;
  final String title;
  final String author;
  final String price;
  final VoidCallback? onTap;

  const BookCard({
    super.key,
    this.imagePath = '',
    this.imageUrl = '',
    required this.title,
    this.author = '',
    required this.price,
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
      return Image.asset(
        imagePath,
        width: 120,
        height: 165,
        fit: BoxFit.cover,
      );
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 120,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _buildCover(),
            ),
            SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF121212),
              ),
            ),
            if (author.isNotEmpty) ...[
              SizedBox(height: 2),
              Text(
                author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFFA6A6A6),
                ),
              ),
            ],
            SizedBox(height: 4),
            Text(
              price,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF54408C),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
