import 'package:flutter/material.dart';

class SpecialOffer extends StatelessWidget {
  final String title;
  final String discount;
  final String imagePath;
  final String imageUrl;
  final VoidCallback? onOrderNow;

  const SpecialOffer({
    super.key,
    required this.title,
    required this.discount,
    this.imagePath = '',
    this.imageUrl = '',
    this.onOrderNow,
  });

  Widget _buildBannerImage() {
    if (imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          imageUrl,
          width: 99,
          height: 114,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildPlaceholder(),
        ),
      );
    }
    if (imagePath.isNotEmpty) {
      return Image.asset(
        imagePath,
        width: 99,
        height: 114,
        fit: BoxFit.contain,
      );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 99,
      height: 114,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F0FA),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(
        Icons.local_offer_outlined,
        color: Color(0xFF54408C),
        size: 36,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final darkMode = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      height: 146,
      padding: EdgeInsets.only(left: 24, top: 16, bottom: 16, right: 16),
      decoration: BoxDecoration(
        color: darkMode ? colors.surfaceContainerHigh : const Color(0xFFFAF9FD),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'OpenSans',
                    fontSize: 20,
                    fontWeight: FontWeight(700),
                    color: colors.onSurface,
                  ),
                ),

                SizedBox(height: 4),
                Text(
                  discount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontWeight: FontWeight(400),
                    fontSize: 14,
                    color: colors.onSurface,
                  ),
                ),
                SizedBox(height: 10),
                SizedBox(
                  width: 118,
                  height: 36,
                  child: ElevatedButton(
                    onPressed: onOrderNow,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(40),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      "Order Now",
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 14,
                        fontWeight: FontWeight(700),
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildBannerImage(),
        ],
      ),
    );
  }
}
