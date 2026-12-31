import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/email_service.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:intl/intl.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _backgroundColor = Color(0xFFFFFFFF);
  static const Color _fieldFillColor = Color(0xFFF9F9F9);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);
  static const Color _dangerColor = Color(0xFFEF5A56);

  static const List<String> _statuses = [
    'pending',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedStatusFilter = 'all';
  String _role = 'user';
  List<String> _permissions = [];
  bool _isCheckingAccess = true;

  bool get _canManageOrders =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('orders'));

  @override
  void initState() {
    super.initState();
    _role = SharedPrefsHelper.getData(key: 'userRole') ?? 'user';
    _loadAccess();
  }

  Future<void> _loadAccess() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isCheckingAccess = false);
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      final fetchedRole = data?['role'] as String?;
      final rawPerms = data?['permissions'];
      final fetchedPerms = rawPerms is List
          ? rawPerms.map((e) => e.toString()).toList()
          : <String>[];

      if (!mounted) return;
      if (fetchedRole != null) {
        SharedPrefsHelper.saveData(key: 'userRole', value: fetchedRole);
      }
      setState(() {
        if (fetchedRole != null) _role = fetchedRole;
        _permissions = fetchedPerms;
        _isCheckingAccess = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isCheckingAccess = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
        return const Color(0xFFE8F7EE);
      case 'cancelled':
        return const Color(0xFFFDECEC);
      default:
        return const Color(0xFFF3F3F3);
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
        return const Color(0xFF1E8E4E);
      case 'cancelled':
        return _dangerColor;
      default:
        return const Color(0xFF666666);
    }
  }

  Future<void> _updateOrderStatus({
    required String orderId,
    required Map<String, dynamic> orderData,
    required String newStatus,
  }) async {
    final currentStatus =
        (orderData['status'] as String? ?? 'pending').toLowerCase();
    if (newStatus == currentStatus) return;

    final shortId = _shortId(orderId);
    final userId = (orderData['userId'] as String? ?? '').trim();
    final customerEmail = (orderData['customerEmail'] as String? ?? '').trim();
    final customerName = (orderData['customerName'] as String? ?? 'Customer').trim();
    final totalPrice = _parseNum(orderData['totalPrice']);

    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Create in-app notification for the customer
      if (userId.isNotEmpty) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('notifications')
              .add({
            'orderId': orderId,
            'title': 'Order #$shortId status changed to ${newStatus.toUpperCase()}',
            'message':
                'Your order #$shortId is now ${newStatus.toUpperCase()}.',
            'type': 'status_update',
            'isRead': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('Notification write warning: $e');
        }
      }

      // Send email via Google Apps Script (safe / non-blocking)
      EmailService.sendOrderEmail(
        to: customerEmail,
        customerName: customerName,
        orderId: shortId,
        status: newStatus,
        type: 'status_update',
        totalPrice: totalPrice,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Order #$shortId updated to ${newStatus.toUpperCase()}',
            ),
            backgroundColor: _primaryColor,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to update order: $e'),
            backgroundColor: _dangerColor,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool showLoadingAccess = _isCheckingAccess && _role == 'staff';

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: _textColor,
        title: const Text(
          'Manage Orders',
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: _textColor,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _borderColor),
        ),
      ),
      body: SafeArea(
        child: showLoadingAccess
            ? const Center(
                child: CircularProgressIndicator(color: _primaryColor),
              )
            : !_canManageOrders
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 56,
                            color: _subtitleColor,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Access Denied',
                            style: TextStyle(
                              fontFamily: 'Open Sans',
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                              color: _textColor,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'You do not have permission to manage orders.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14,
                              color: _subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) {
                                setState(() {
                                  _searchQuery = value.trim().toLowerCase();
                                });
                              },
                              decoration: InputDecoration(
                                hintText:
                                    'Search by order ID, name, or email...',
                                hintStyle: const TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 14,
                                  color: _subtitleColor,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  color: _primaryColor,
                                ),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          color: _subtitleColor,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _searchQuery = '');
                                        },
                                      )
                                    : null,
                                filled: true,
                                fillColor: _fieldFillColor,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide:
                                      const BorderSide(color: _borderColor),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide:
                                      const BorderSide(color: _borderColor),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide:
                                      const BorderSide(color: _primaryColor),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 40,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              children: ['all', ..._statuses].map((status) {
                                final isSelected =
                                    _selectedStatusFilter == status;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(
                                      status[0].toUpperCase() +
                                          status.substring(1),
                                    ),
                                    selected: isSelected,
                                    onSelected: (_) {
                                      setState(() {
                                        _selectedStatusFilter = status;
                                      });
                                    },
                                    selectedColor: _primaryColor,
                                    backgroundColor: _fieldFillColor,
                                    labelStyle: TextStyle(
                                      fontFamily: 'Roboto',
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                      color: isSelected
                                          ? Colors.white
                                          : _textColor,
                                    ),
                                    side: BorderSide(
                                      color: isSelected
                                          ? _primaryColor
                                          : _borderColor,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('orders')
                                  .snapshots(),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                        ConnectionState.waiting &&
                                    !snapshot.hasData) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                      color: _primaryColor,
                                    ),
                                  );
                                }

                                if (snapshot.hasError) {
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text(
                                        'Could not load orders. Please try again.',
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
                                  final aData =
                                      a.data() as Map<String, dynamic>? ?? {};
                                  final bData =
                                      b.data() as Map<String, dynamic>? ?? {};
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

                                final filteredDocs = docs.where((doc) {
                                  final data =
                                      doc.data() as Map<String, dynamic>? ?? {};
                                  final status =
                                      (data['status'] as String? ?? 'pending')
                                          .toLowerCase();
                                  if (_selectedStatusFilter != 'all' &&
                                      status != _selectedStatusFilter) {
                                    return false;
                                  }
                                  if (_searchQuery.isEmpty) return true;
                                  final id = doc.id.toLowerCase();
                                  final shortId = _shortId(doc.id).toLowerCase();
                                  final name =
                                      (data['customerName'] as String? ?? '')
                                          .toLowerCase();
                                  final email =
                                      (data['customerEmail'] as String? ?? '')
                                          .toLowerCase();
                                  return id.contains(_searchQuery) ||
                                      shortId.contains(_searchQuery) ||
                                      name.contains(_searchQuery) ||
                                      email.contains(_searchQuery);
                                }).toList();

                                if (filteredDocs.isEmpty) {
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text(
                                        'No orders found.',
                                        style: TextStyle(
                                          fontFamily: 'Roboto',
                                          fontSize: 14,
                                          color: _subtitleColor,
                                        ),
                                      ),
                                    ),
                                  );
                                }

                                return ListView.separated(
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 4, 20, 24),
                                  itemCount: filteredDocs.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) {
                                    final doc = filteredDocs[index];
                                    final data =
                                        doc.data() as Map<String, dynamic>? ??
                                            {};
                                    final shortId = _shortId(doc.id);
                                    final status =
                                        (data['status'] as String? ?? 'pending')
                                            .toLowerCase();
                                    final safeStatus =
                                        _statuses.contains(status)
                                            ? status
                                            : 'pending';
                                    final name =
                                        (data['customerName'] as String? ??
                                                'Customer')
                                            .trim();
                                    final email =
                                        (data['customerEmail'] as String? ?? '')
                                            .trim();
                                    final phone =
                                        (data['phone'] as String? ?? '').trim();
                                    final address =
                                        (data['address'] as String? ?? '')
                                            .trim();
                                    final total =
                                        _parseNum(data['totalPrice']);
                                    final rawItems = data['items'];
                                    final items = rawItems is List
                                        ? rawItems
                                        : const <dynamic>[];
                                    final dateStr =
                                        _formatDate(data['createdAt']);

                                    return Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: _backgroundColor,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: _borderColor),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Order #$shortId',
                                                style: const TextStyle(
                                                  fontFamily: 'Open Sans',
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 15,
                                                  color: _textColor,
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _statusBgColor(
                                                    safeStatus,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  safeStatus.toUpperCase(),
                                                  style: TextStyle(
                                                    fontFamily: 'Roboto',
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 11,
                                                    color: _statusTextColor(
                                                      safeStatus,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (dateStr.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              dateStr,
                                              style: const TextStyle(
                                                fontFamily: 'Roboto',
                                                fontSize: 12,
                                                color: _subtitleColor,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 8),
                                          Text(
                                            '$name${email.isNotEmpty ? ' • $email' : ''}',
                                            style: const TextStyle(
                                              fontFamily: 'Roboto',
                                              fontWeight: FontWeight.w500,
                                              fontSize: 13,
                                              color: _textColor,
                                            ),
                                          ),
                                          if (phone.isNotEmpty ||
                                              address.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              [phone, address]
                                                  .where((e) => e.isNotEmpty)
                                                  .join(' • '),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: 'Roboto',
                                                fontSize: 12,
                                                color: _subtitleColor,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${items.length} item(s) • ${_formatPrice(total)}',
                                                  style: const TextStyle(
                                                    fontFamily: 'Open Sans',
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                    color: _primaryColor,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _fieldFillColor,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: _borderColor,
                                                  ),
                                                ),
                                                child: DropdownButtonHideUnderline(
                                                  child: DropdownButton<String>(
                                                    value: safeStatus,
                                                    isDense: true,
                                                    style: const TextStyle(
                                                      fontFamily: 'Roboto',
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 13,
                                                      color: _textColor,
                                                    ),
                                                    items: _statuses
                                                        .map(
                                                          (s) =>
                                                              DropdownMenuItem(
                                                            value: s,
                                                            child: Text(
                                                              s[0].toUpperCase() +
                                                                  s.substring(
                                                                    1,
                                                                  ),
                                                            ),
                                                          ),
                                                        )
                                                        .toList(),
                                                    onChanged: (value) {
                                                      if (value == null) return;
                                                      _updateOrderStatus(
                                                        orderId: doc.id,
                                                        orderData: data,
                                                        newStatus: value,
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }
}
