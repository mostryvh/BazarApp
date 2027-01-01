import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class CategoryItemCard extends StatefulWidget {
  final String imagePath;
  final String imageUrl;
  final String nameBook;
  final String author;
  final String pricBook;
  final String bookId;
  final double averageRating;
  final int reviewsCount;
  final String? heroTag;
  final VoidCallback? onTap;

  const CategoryItemCard({
    super.key,
    this.imagePath = '',
    this.imageUrl = '',
    required this.nameBook,
    this.author = '',
    required this.pricBook,
    required this.bookId,
    this.averageRating = 0,
    this.reviewsCount = 0,
    this.heroTag,
    this.onTap,
  });

  @override
  State<CategoryItemCard> createState() => _CategoryItemCardState();
}

class _CategoryItemCardState extends State<CategoryItemCard> {
  Widget _buildThumbnail(BuildContext context) {
    if (widget.imageUrl.isNotEmpty) {
      return Image.network(
        widget.imageUrl,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildPlaceholder(context),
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
    return _buildPlaceholder(context);
  }

  Widget _buildPlaceholder(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 48,
      height: 48,
      color: colors.surfaceContainerHighest,
      child: Icon(Icons.menu_book_rounded, color: colors.primary, size: 24),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    var favoritBox = Hive.box("favorites");
    bool isFavorite = favoritBox.containsKey(widget.bookId);
    final String savedImage = widget.imageUrl.isNotEmpty
        ? widget.imageUrl
        : widget.imagePath;
    final thumbnail = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: _buildThumbnail(context),
    );

    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          if (widget.heroTag != null && widget.heroTag!.isNotEmpty)
            Hero(tag: widget.heroTag!, child: thumbnail)
          else
            thumbnail,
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
                    color: colors.onSurface,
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
                      color: colors.onSurfaceVariant,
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
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 2),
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
                        widget.reviewsCount > 0
                            ? '${widget.averageRating.toStringAsFixed(1)} (${widget.reviewsCount})'
                            : 'No ratings',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Roboto',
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
              color: isFavorite ? colors.primary : colors.onSurfaceVariant,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }
}
