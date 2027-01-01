import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/Widget/main_navigation_bar.dart';
import 'package:intl/intl.dart';

class OrderHistory extends StatefulWidget {
  final bool showBottomNavigationBar;

  const OrderHistory({super.key, this.showBottomNavigationBar = false});

  @override
  State<OrderHistory> createState() => _OrderHistoryState();
}

class _OrderHistoryState extends State<OrderHistory> {
  Color get _primaryColor => Theme.of(context).colorScheme.primary;
  Color get _primaryLightColor =>
      Theme.of(context).brightness == Brightness.dark
      ? Theme.of(context).colorScheme.surfaceContainerHighest
      : const Color(0xFFF3F0FA);
  Color get _backgroundColor => Theme.of(context).colorScheme.surface;
  Color get _borderColor => Theme.of(context).dividerColor;
  Color get _textColor => Theme.of(context).colorScheme.onSurface;
  Color get _subtitleColor => Theme.of(context).colorScheme.onSurfaceVariant;
  static const Color _dangerColor = Color(0xFFEF5A56);
  static const Color _successColor = Color(0xFF1E8E4E);

  static const List<String> _timelineSteps = [
    'pending',
    'processing',
    'shipped',
    'delivered',
  ];

  String _shortId(String docId) {
    return docId.length > 8
        ? docId.substring(0, 8).toUpperCase()
        : docId.toUpperCase();
  }

  num _parseNum(dynamic value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatPrice(num value) {
    return value == value.roundToDouble()
        ? '\$${value.toInt()}'
        : '\$${value.toStringAsFixed(2)}';
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp is! Timestamp) return '';
    return DateFormat('MMM d, yyyy • h:mm a').format(timestamp.toDate());
  }

  Color _statusBgColor(String status) {
    switch (status) {
      case 'pending':
        return const Color(0xFFFFF4E5);
      case 'processing':
        return const Color(0xFFE8F4FD);
      case 'shipped':
        return _primaryLightColor;
      case 'delivered':
        return Theme.of(context).colorScheme.tertiaryContainer;
      case 'cancelled':
        return Theme.of(context).colorScheme.errorContainer;
      default:
        return Theme.of(context).colorScheme.surfaceContainerHighest;
    }
  }

  Color _statusTextColor(String status) {
    switch (status) {
      case 'pending':
        return const Color(0xFFB26A00);
      case 'processing':
        return const Color(0xFF1E6FA8);
      case 'shipped':
        return _primaryColor;
      case 'delivered':
        return _successColor;
      case 'cancelled':
        return _dangerColor;
      default:
        return const Color(0xFF666666);
    }
  }

  int _totalItemsCount(List<dynamic> items) {
    int total = 0;
    for (final item in items) {
      if (item is Map) {
        final rawQty = item['quantity'];
        total += rawQty is int
            ? rawQty
            : (rawQty is num
                  ? rawQty.toInt()
                  : (int.tryParse(rawQty?.toString() ?? '') ?? 1));
      }
    }
    return total;
  }

  Widget _buildStatusTimeline(String status) {
    if (status == 'cancelled') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFDECEC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel_outlined, color: _dangerColor, size: 20),
            SizedBox(width: 8),
            Text(
              'This order was cancelled.',
              style: TextStyle(
                fontFamily: 'Roboto',
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: _dangerColor,
              ),
            ),
          ],
        ),
      );
    }

    final currentStep = _timelineSteps.indexOf(status);
    final activeIndex = currentStep == -1 ? 0 : currentStep;

    return Row(
      children: List.generate(_timelineSteps.length, (index) {
        final isCompleted = index <= activeIndex;
        final label = _timelineSteps[index];
        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 2,
                      color: index == 0
                          ? Colors.transparent
                          : (isCompleted ? _primaryColor : _borderColor),
                    ),
                  ),
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: isCompleted ? _primaryColor : _backgroundColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isCompleted ? _primaryColor : _borderColor,
                        width: 2,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 2,
                      color: index == _timelineSteps.length - 1
                          ? Colors.transparent
                          : (index < activeIndex
                                ? _primaryColor
                                : _borderColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                label[0].toUpperCase() + label.substring(1),
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 11,
                  fontWeight: isCompleted ? FontWeight.w600 : FontWeight.w400,
                  color: isCompleted ? _primaryColor : _subtitleColor,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  void _showOrderDetails(
    BuildContext context, {
    required String docId,
    required Map<String, dynamic> data,
  }) {
    final shortId = _shortId(docId);
    final status = (data['status'] as String? ?? 'pending').toLowerCase();
    final dateStr = _formatDate(data['createdAt']);
    final address = (data['address'] as String? ?? '').trim();
    final phone = (data['phone'] as String? ?? '').trim();
    final notes = (data['notes'] as String? ?? '').trim();
    final discountCode = (data['discountCode'] as String? ?? '').trim();
    final discountAmount = _parseNum(data['discountAmount']);
    final subtotal = _parseNum(data['subtotal']);
    final total = _parseNum(data['totalPrice']);
    final rawItems = data['items'];
    final items = rawItems is List ? rawItems : const <dynamic>[];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Order #$shortId',
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: _textColor,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _statusBgColor(status),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status.toUpperCase(),
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          color: _statusTextColor(status),
                        ),
                      ),
                    ),
                  ],
                ),
                if (dateStr.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    dateStr,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 12,
                      color: _subtitleColor,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _buildStatusTimeline(status),
                const SizedBox(height: 20),
                Text(
                  'Items',
                  style: TextStyle(
                    fontFamily: 'Open Sans',
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: _textColor,
                  ),
                ),
                const SizedBox(height: 10),
                ...items.map((raw) {
                  final item = raw is Map ? Map<String, dynamic>.from(raw) : {};
                  final title = (item['title'] as String? ?? 'Book').trim();
                  final coverUrl = (item['coverUrl'] as String? ?? '').trim();
                  final price = _parseNum(item['price']);
                  final qty = _parseNum(item['quantity']).toInt();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 44,
                            height: 60,
                            color: _primaryLightColor,
                            child: coverUrl.isNotEmpty
                                ? Image.network(
                                    coverUrl,
                                    width: 44,
                                    height: 60,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.menu_book_rounded,
                                      color: _primaryColor,
                                      size: 20,
                                    ),
                                  )
                                : Icon(
                                    Icons.menu_book_rounded,
                                    color: _primaryColor,
                                    size: 20,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: _textColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Qty: $qty × ${_formatPrice(price)}',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 12,
                                  color: _subtitleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _formatPrice(price * qty),
                          style: TextStyle(
                            fontFamily: 'Open Sans',
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: _textColor,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                if (address.isNotEmpty ||
                    phone.isNotEmpty ||
                    notes.isNotEmpty) ...[
                  Divider(color: _borderColor),
                  const SizedBox(height: 8),
                  Text(
                    'Delivery Address',
                    style: TextStyle(
                      fontFamily: 'Open Sans',
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: _textColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (address.isNotEmpty)
                    Text(
                      address,
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 13,
                        color: _textColor,
                      ),
                    ),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Phone: $phone',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 13,
                        color: _subtitleColor,
                      ),
                    ),
                  ],
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Notes: $notes',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 13,
                        color: _subtitleColor,
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 12),
                Divider(color: _borderColor),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Subtotal',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 13,
                        color: _subtitleColor,
                      ),
                    ),
                    Text(
                      _formatPrice(subtotal),
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: _textColor,
                      ),
                    ),
                  ],
                ),
                if (discountAmount > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        discountCode.isNotEmpty
                            ? 'Discount ($discountCode)'
                            : 'Discount',
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 13,
                          color: _subtitleColor,
                        ),
                      ),
                      Text(
                        '-${_formatPrice(discountAmount)}',
                        style: TextStyle(
                          fontFamily: 'Open Sans',
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: _successColor,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total',
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: _textColor,
                      ),
                    ),
                    Text(
                      _formatPrice(total),
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: _primaryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? BackButton(color: Theme.of(context).colorScheme.onSurface)
            : null,
        title: Text(
          "Order History",
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            height: 1.40,
            color: _textColor,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _borderColor),
        ),
      ),
      body: SafeArea(
        child: user == null
            ? Center(
                child: Text(
                  'Please sign in to view your orders.',
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 14,
                    color: _subtitleColor,
                  ),
                ),
              )
            : StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('orders')
                    .where('userId', isEqualTo: user.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return Center(
                      child: CircularProgressIndicator(color: _primaryColor),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Could not load orders. Please try again.',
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

                  final docs = List<QueryDocumentSnapshot>.from(
                    snapshot.data?.docs ?? [],
                  );
                  docs.sort((a, b) {
                    final aData = a.data() as Map<String, dynamic>? ?? {};
                    final bData = b.data() as Map<String, dynamic>? ?? {};
                    final aTime = aData['createdAt'];
                    final bTime = bData['createdAt'];
                    final aMs = aTime is Timestamp
                        ? aTime.millisecondsSinceEpoch
                        : 0;
                    final bMs = bTime is Timestamp
                        ? bTime.millisecondsSinceEpoch
                        : 0;
                    return bMs.compareTo(aMs);
                  });

                  if (docs.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 60,
                              color: _subtitleColor,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No orders yet',
                              style: TextStyle(
                                fontFamily: 'Open Sans',
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                                color: _textColor,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Your completed orders will appear here.',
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
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data =
                              doc.data() as Map<String, dynamic>? ?? {};
                          final shortId = _shortId(doc.id);
                          final status =
                              (data['status'] as String? ?? 'pending')
                                  .toLowerCase();
                          final total = _parseNum(data['totalPrice']);
                          final rawItems = data['items'];
                          final items = rawItems is List
                              ? rawItems
                              : const <dynamic>[];
                          final itemCount = _totalItemsCount(items);
                          final dateStr = _formatDate(data['createdAt']);

                          return Material(
                            color: _backgroundColor,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _showOrderDetails(
                                context,
                                docId: doc.id,
                                data: data,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _borderColor),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Order #$shortId',
                                          style: TextStyle(
                                            fontFamily: 'Open Sans',
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                            color: _textColor,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _statusBgColor(status),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            status.toUpperCase(),
                                            style: TextStyle(
                                              fontFamily: 'Roboto',
                                              fontWeight: FontWeight.w700,
                                              fontSize: 11,
                                              color: _statusTextColor(status),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (dateStr.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        dateStr,
                                        style: TextStyle(
                                          fontFamily: 'Roboto',
                                          fontSize: 12,
                                          color: _subtitleColor,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '$itemCount ${itemCount == 1 ? 'item' : 'items'}',
                                          style: TextStyle(
                                            fontFamily: 'Roboto',
                                            fontSize: 13,
                                            color: _subtitleColor,
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            Text(
                                              _formatPrice(total),
                                              style: TextStyle(
                                                fontFamily: 'Open Sans',
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                                color: _primaryColor,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 18,
                                              color: _subtitleColor,
                                            ),
                                          ],
                                        ),
                                      ],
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
      bottomNavigationBar: widget.showBottomNavigationBar
          ? const MainNavigationBar(currentIndex: 3)
          : null,
    );
  }
}
