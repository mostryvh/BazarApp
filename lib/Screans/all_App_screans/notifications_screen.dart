import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _backgroundColor = Color(0xFFFFFFFF);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);

  Future<void> _markAsRead(String uid, String docId) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(docId)
          .update({'isRead': true});
    } catch (_) {}
  }

  Future<void> _markAllAsRead(
    BuildContext context,
    String uid,
    List<QueryDocumentSnapshot> docs,
  ) async {
    final unreadDocs = docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      return data['isRead'] != true;
    }).toList();

    if (unreadDocs.isEmpty) return;

    try {
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in unreadDocs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('All notifications marked as read'),
            backgroundColor: _primaryColor,
          ),
        );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to update notifications: $e'),
            backgroundColor: const Color(0xFFEF5A56),
          ),
        );
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp is! Timestamp) return '';
    return DateFormat('MMM d, yyyy • h:mm a').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: _backgroundColor,
        appBar: AppBar(
          backgroundColor: _backgroundColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          foregroundColor: _textColor,
          title: const Text(
            'Notifications',
            style: TextStyle(
              fontFamily: 'Open Sans',
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: _textColor,
            ),
          ),
        ),
        body: const Center(
          child: Text(
            'Please sign in to view your notifications.',
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 14,
              color: _subtitleColor,
            ),
          ),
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
        final docs = List<QueryDocumentSnapshot>.from(
          snapshot.data?.docs ?? [],
        );
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>? ?? {};
          final bData = b.data() as Map<String, dynamic>? ?? {};
          final aTime = aData['createdAt'];
          final bTime = bData['createdAt'];
          final aMs = aTime is Timestamp ? aTime.millisecondsSinceEpoch : 0;
          final bMs = bTime is Timestamp ? bTime.millisecondsSinceEpoch : 0;
          return bMs.compareTo(aMs);
        });

        final hasUnread = docs.any((doc) {
          final data = doc.data() as Map<String, dynamic>? ?? {};
          return data['isRead'] != true;
        });

        return Scaffold(
          backgroundColor: _backgroundColor,
          appBar: AppBar(
            backgroundColor: _backgroundColor,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            foregroundColor: _textColor,
            title: const Text(
              'Notifications',
              style: TextStyle(
                fontFamily: 'Open Sans',
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: _textColor,
              ),
            ),
            actions: [
              if (hasUnread)
                TextButton(
                  onPressed: () => _markAllAsRead(context, user.uid, docs),
                  child: const Text(
                    'Mark all as read',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: _primaryColor,
                    ),
                  ),
                ),
            ],
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, thickness: 1, color: _borderColor),
            ),
          ),
          body: SafeArea(
            child: Builder(
              builder: (context) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: _primaryColor),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Could not load notifications. Please try again.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 14,
                          color: _subtitleColor,
                        ),
                      ),
                    ),
                  );
                }

                if (docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 60,
                            color: _subtitleColor,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No notifications yet',
                            style: TextStyle(
                              fontFamily: 'Open Sans',
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                              color: _textColor,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Order updates will appear here.',
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14,
                              color: _subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final data =
                            doc.data() as Map<String, dynamic>? ?? {};
                        final title =
                            (data['title'] as String? ?? 'Notification').trim();
                        final message =
                            (data['message'] as String? ?? '').trim();
                        final bool isRead = data['isRead'] == true;
                        final dateStr = _formatDate(data['createdAt']);

                        return Material(
                          color: isRead ? _backgroundColor : _primaryLightColor,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: isRead
                                ? null
                                : () => _markAsRead(user.uid, doc.id),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isRead
                                      ? _borderColor
                                      : _primaryColor.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isRead
                                          ? const Color(0xFFF3F3F3)
                                          : _primaryColor.withValues(
                                              alpha: 0.12,
                                            ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.local_shipping_outlined,
                                      size: 20,
                                      color: isRead
                                          ? _subtitleColor
                                          : _primaryColor,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                title,
                                                style: TextStyle(
                                                  fontFamily: 'Open Sans',
                                                  fontWeight: isRead
                                                      ? FontWeight.w600
                                                      : FontWeight.w700,
                                                  fontSize: 14,
                                                  color: _textColor,
                                                ),
                                              ),
                                            ),
                                            if (!isRead)
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: const BoxDecoration(
                                                  color: _primaryColor,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                        if (message.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            message,
                                            style: const TextStyle(
                                              fontFamily: 'Roboto',
                                              fontSize: 13,
                                              color: Color(0xFF555555),
                                            ),
                                          ),
                                        ],
                                        if (dateStr.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            dateStr,
                                            style: const TextStyle(
                                              fontFamily: 'Roboto',
                                              fontSize: 11,
                                              color: _subtitleColor,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
