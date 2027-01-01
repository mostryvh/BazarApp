import 'package:flutter/material.dart';

class ProfileOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const ProfileOption({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 4.0),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: colors.primary.withValues(alpha: 0.08),
        child: Icon(icon, color: colors.primary, size: 24),
      ),

      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'Roboto',
          fontWeight: FontWeight(500),
          fontSize: 16,
          height: 1.50,
          color: colors.onSurface,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: colors.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
