import 'package:flutter/material.dart';

class Authors extends StatelessWidget {
  final String imagePath;
  final String photoUrl;
  final String authorName;
  final String authorClassification;
  final VoidCallback? onTap;

  const Authors({
    super.key,
    this.imagePath = '',
    this.photoUrl = '',
    required this.authorName,
    required this.authorClassification,
    this.onTap,
  });

  Widget _buildAvatar() {
    return ClipOval(
      child: Container(
        width: 80,
        height: 80,
        color: const Color.fromARGB(255, 236, 236, 236),
        child: photoUrl.isNotEmpty
            ? Image.network(
                photoUrl,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.person_outline_rounded,
                  color: Color(0xFF54408C),
                  size: 36,
                ),
              )
            : imagePath.isNotEmpty
                ? Image.asset(
                    imagePath,
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  )
                : const Icon(
                    Icons.person_outline_rounded,
                    color: Color(0xFF54408C),
                    size: 36,
                  ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 120,
        child: Column(
          children: [
            _buildAvatar(),
            SizedBox(height: 12),
            Text(
              authorName,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontWeight: FontWeight(500),
                fontSize: 16,
                height: 1.5,
                color: Color(0xFF121212),
              ),
            ),
            SizedBox(height: 6),
            Text(
              authorClassification,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontWeight: FontWeight(400),
                fontSize: 14,
                height: 1.4,
                color: Color(0xFFA6A6A6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
