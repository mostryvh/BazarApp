import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class CategoryItemCard extends StatefulWidget {
  final String imagePath;
  final String imageUrl;
  final String nameBook;
  final String author;
  final String pricBook;
  final String bookId;
  final VoidCallback? onTap;

  const CategoryItemCard({
    super.key,
    this.imagePath = '',
    this.imageUrl = '',
    required this.nameBook,
    this.author = '',
    required this.pricBook,
    required this.bookId,
    this.onTap,
  });

  @override
  State<CategoryItemCard> createState() => _CategoryItemCardState();
}

class _CategoryItemCardState extends State<CategoryItemCard> {
  Widget _buildThumbnail() {
    if (widget.imageUrl.isNotEmpty) {
      return Image.network(
        widget.imageUrl,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildPlaceholder(),
      );
    }
    if (widget.imagePath.isNotEmpty) {
      return Image.asset(
        widget.imagePath,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
      );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 48,
      height: 48,
      color: const Color(0xFFF3F0FA),
      child: const Icon(
        Icons.menu_book_rounded,
        color: Color(0xFF54408C),
        size: 24,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var favoritBox = Hive.box("favorites");
    bool isFavorite = favoritBox.containsKey(widget.bookId);
    final String savedImage =
        widget.imageUrl.isNotEmpty ? widget.imageUrl : widget.imagePath;

    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: _buildThumbnail(),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.nameBook,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontWeight: FontWeight(500),
                    fontSize: 16,
                    height: 1.50,
                    color: Color(0xFF121212),
                  ),
                ),
                if (widget.author.isNotEmpty) ...[
                  SizedBox(height: 2),
                  Text(
                    widget.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight(400),
                      fontSize: 12,
                      color: Color(0xFFA6A6A6),
                    ),
                  ),
                ],
                SizedBox(height: 4),
                Text(
                  widget.pricBook,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontWeight: FontWeight(400),
                    fontSize: 14,
                    height: 1.40,
                    letterSpacing: 0.3,
                    color: Color(0xFF54408C),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                if (isFavorite) {
                  favoritBox.delete(widget.bookId);
                } else {
                  favoritBox.put(widget.bookId, {
                    'id': widget.bookId,
                    'name': widget.nameBook,
                    'price': widget.pricBook,
                    'image': savedImage,
                  });
                }
              });
            },
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? Color(0xFF54408C) : Colors.black,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }
}
