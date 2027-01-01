import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class AdminAnalyticsSection extends StatefulWidget {
  const AdminAnalyticsSection({super.key});

  @override
  State<AdminAnalyticsSection> createState() => _AdminAnalyticsSectionState();
}

class _AdminAnalyticsSectionState extends State<AdminAnalyticsSection> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);
  static const Map<String, Color> _statusColors = {
    'pending': Color(0xFFF2A900),
    'processing': Color(0xFF4B87D1),
    'shipped': Color(0xFF9A67C7),
    'delivered': Color(0xFF2E9D63),
    'cancelled': Color(0xFFEF5A56),
    'other': Color(0xFF8B8B8B),
  };

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _ordersStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _booksStream;

  @override
  void initState() {
    super.initState();
    _ordersStream = FirebaseFirestore.instance.collection('orders').snapshots();
    _booksStream = FirebaseFirestore.instance.collection('books').snapshots();
  }

  double _parseAmount(dynamic value) {
    final parsed = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    return parsed != null && parsed.isFinite && parsed > 0 ? parsed : 0;
  }

  int _parseCount(dynamic value) {
    final parsed = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '');
    return parsed != null && parsed > 0 ? parsed : 0;
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  bool _countsAsSale(Map<String, dynamic> data) {
    final status = (data['status']?.toString() ?? '').toLowerCase();
    if (status == 'cancelled') return false;
    final paymentStatus = (data['paymentStatus']?.toString() ?? '')
        .toLowerCase();
    return const {'delivered', 'completed', 'approved'}.contains(status) ||
        paymentStatus == 'verified';
  }

  _OrderAnalytics _calculateAnalytics(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> books,
  ) {
    final statusCounts = <String, int>{};
    var sales = 0.0;
    var completedOrders = 0;
    final quantities = <String, int>{};
    final titles = <String, String>{};

    for (final order in orders) {
      final data = order.data();
      final rawStatus = (data['status']?.toString() ?? '').trim().toLowerCase();
      final status = rawStatus.isEmpty ? 'other' : rawStatus;
      statusCounts.update(
        status,
        (currentCount) => currentCount + 1,
        ifAbsent: () => 1,
      );

      if (!_countsAsSale(data)) continue;
      sales += _parseAmount(data['totalPrice']);
      completedOrders++;

      final items = data['items'];
      if (items is! List) continue;
      for (final rawItem in items) {
        final item = _asMap(rawItem);
        final id = (item['bookId']?.toString() ?? '').trim();
        final title = (item['title']?.toString() ?? '').trim();
        final key = id.isNotEmpty ? id : title.toLowerCase();
        final quantity = _parseCount(item['quantity']);
        if (key.isEmpty || quantity == 0) continue;
        quantities.update(
          key,
          (currentQuantity) => currentQuantity + quantity,
          ifAbsent: () => quantity,
        );
        if (title.isNotEmpty) titles[key] = title;
      }
    }

    final bookTitles = <String, String>{};
    for (final book in books) {
      final title = (book.data()['title']?.toString() ?? '').trim();
      if (title.isNotEmpty) bookTitles[book.id] = title;
    }

    final topBooks = quantities.entries.map((entry) {
      return _BestSeller(
        title: bookTitles[entry.key] ?? titles[entry.key] ?? 'Untitled Book',
        quantity: entry.value,
      );
    }).toList()..sort((a, b) => b.quantity.compareTo(a.quantity));

    return _OrderAnalytics(
      sales: sales,
      completedOrders: completedOrders,
      statusCounts: statusCounts,
      bestSellers: topBooks.take(5).toList(),
    );
  }

  Widget _panel({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Open Sans',
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: _textColor,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildStatusPanel(Map<String, int> counts) {
    final sections = counts.entries.map((entry) {
      final color = _statusColors[entry.key] ?? _statusColors['other']!;
      return PieChartSectionData(
        color: color,
        value: entry.value.toDouble(),
        title: '${entry.value}',
        radius: 52,
        titleStyle: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      );
    }).toList();

    return _panel(
      title: 'Order Status Distribution',
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sections: sections,
                centerSpaceRadius: 42,
                sectionsSpace: 2,
                startDegreeOffset: -90,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: counts.entries.map((entry) {
              final color = _statusColors[entry.key] ?? _statusColors['other']!;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${entry.key[0].toUpperCase()}${entry.key.substring(1)} (${entry.value})',
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 12,
                      color: _subtitleColor,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBooks(List<_BestSeller> books) {
    if (books.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text(
            'No completed sales yet.',
            style: TextStyle(color: _subtitleColor),
          ),
        ),
      );
    }

    final maxQuantity = books.first.quantity;
    return Column(
      children: books.map((book) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      book.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _textColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${book.quantity} sold',
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 12,
                      color: _subtitleColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: book.quantity / maxQuantity,
                minHeight: 7,
                borderRadius: BorderRadius.circular(8),
                color: _primaryColor,
                backgroundColor: const Color(0xFFF3F0FA),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyState() {
    return _panel(
      title: 'Sales Analytics',
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            Icon(Icons.analytics_outlined, size: 42, color: _primaryColor),
            SizedBox(height: 10),
            Text(
              'No orders to analyze yet.',
              style: TextStyle(
                fontFamily: 'Open Sans',
                fontWeight: FontWeight.w600,
                color: _textColor,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Sales and book rankings will appear here when orders arrive.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 13,
                color: _subtitleColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalytics(_OrderAnalytics analytics) {
    final statusEntries = analytics.statusCounts.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F0FA),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Sales',
                    style: TextStyle(color: _subtitleColor, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '\$${analytics.sales.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontFamily: 'Open Sans',
                      fontWeight: FontWeight.w700,
                      fontSize: 24,
                      color: _primaryColor,
                    ),
                  ),
                ],
              ),
              Text(
                '${analytics.completedOrders} completed / approved',
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 13,
                  color: _subtitleColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 760) {
              return Column(
                children: [
                  _buildStatusPanel(Map.fromEntries(statusEntries)),
                  const SizedBox(height: 16),
                  _panel(
                    title: 'Top 5 Best-Selling Books',
                    child: _buildTopBooks(analytics.bestSellers),
                  ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildStatusPanel(Map.fromEntries(statusEntries)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _panel(
                    title: 'Top 5 Best-Selling Books',
                    child: _buildTopBooks(analytics.bestSellers),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Sales Analytics',
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: _textColor,
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _ordersStream,
          builder: (context, ordersSnapshot) {
            if (ordersSnapshot.connectionState == ConnectionState.waiting &&
                !ordersSnapshot.hasData) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(color: _primaryColor),
                ),
              );
            }
            if (ordersSnapshot.hasError) {
              return _panel(
                title: 'Analytics unavailable',
                child: const Text(
                  'Could not load order analytics. Please try again.',
                  style: TextStyle(color: _subtitleColor),
                ),
              );
            }

            final orders = ordersSnapshot.data?.docs ?? [];
            if (orders.isEmpty) return _buildEmptyState();

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _booksStream,
              builder: (context, booksSnapshot) {
                if (booksSnapshot.connectionState == ConnectionState.waiting &&
                    !booksSnapshot.hasData) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: _primaryColor),
                    ),
                  );
                }

                final analytics = _calculateAnalytics(
                  orders,
                  booksSnapshot.data?.docs ?? [],
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (booksSnapshot.hasError) ...[
                      const Text(
                        'Book titles could not be refreshed; order item names are shown where available.',
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 12,
                          color: _subtitleColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    _buildAnalytics(analytics),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _OrderAnalytics {
  final double sales;
  final int completedOrders;
  final Map<String, int> statusCounts;
  final List<_BestSeller> bestSellers;

  const _OrderAnalytics({
    required this.sales,
    required this.completedOrders,
    required this.statusCounts,
    required this.bestSellers,
  });
}

class _BestSeller {
  final String title;
  final int quantity;

  const _BestSeller({required this.title, required this.quantity});
}
