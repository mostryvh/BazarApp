import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/email_service.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _backgroundColor = Color(0xFFFFFFFF);
  static const Color _fieldFillColor = Color(0xFFF9F9F9);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);
  static const Color _dangerColor = Color(0xFFEF5A56);
  static const Color _successColor = Color(0xFF1E8E4E);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  bool _isPlacingOrder = false;

  @override
  void initState() {
    super.initState();
    _prefillUserInfo();
  }

  Future<void> _prefillUserInfo() async {
    _nameController.text = SharedPrefsHelper.getData(key: 'userName') ?? '';
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      if (!mounted || data == null) return;
      final fetchedName = (data['name'] as String? ?? '').trim();
      final fetchedPhone = (data['phone'] as String? ?? '').trim();
      if (fetchedName.isNotEmpty && _nameController.text.trim().isEmpty) {
        _nameController.text = fetchedName;
      }
      if (fetchedPhone.isNotEmpty && _phoneController.text.trim().isEmpty) {
        _phoneController.text = fetchedPhone;
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatPrice(double value) {
    return value == value.roundToDouble()
        ? '\$${value.toStringAsFixed(0)}'
        : '\$${value.toStringAsFixed(2)}';
  }

  Future<void> _placeOrder() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final cartCubit = context.read<CartCubit>();
    final cartState = cartCubit.state;
    if (cartState.items.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Your cart is empty.'),
            backgroundColor: _dangerColor,
          ),
        );
      return;
    }

    setState(() => _isPlacingOrder = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final firestore = FirebaseFirestore.instance;
      final booksRef = firestore.collection('books');
      final orderRef = firestore.collection('orders').doc();

      await firestore.runTransaction((transaction) async {
        // 1. Read all book documents first (required by Firestore transactions)
        final Map<String, DocumentSnapshot<Map<String, dynamic>>> bookDocs = {};
        for (final item in cartState.items) {
          final snap = await transaction.get(booksRef.doc(item.bookId));
          bookDocs[item.bookId] = snap;
        }

        // 2. Validate stock for every item
        final Map<String, int> nextStocks = {};
        for (final item in cartState.items) {
          final snap = bookDocs[item.bookId]!;
          if (!snap.exists) {
            throw Exception('"${item.title}" is no longer available.');
          }
          final data = snap.data() ?? {};
          final rawStock = data['stock'];
          final int currentStock = rawStock is int
              ? rawStock
              : (rawStock is num
                  ? rawStock.toInt()
                  : (int.tryParse(rawStock?.toString() ?? '') ?? 0));

          if (currentStock < item.quantity) {
            throw Exception(
              'Insufficient stock for "${item.title}" (available: $currentStock).',
            );
          }

          final updatedStock = currentStock - item.quantity;
          nextStocks[item.bookId] = updatedStock < 0 ? 0 : updatedStock;
        }

        // 3. Decrement stock safely for all books
        for (final item in cartState.items) {
          transaction.update(booksRef.doc(item.bookId), {
            'stock': nextStocks[item.bookId],
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        // 4. Create the order document
        transaction.set(orderRef, {
          'userId': user?.uid ?? '',
          'customerName': _nameController.text.trim(),
          'customerEmail':
              user?.email ?? SharedPrefsHelper.getData(key: 'userEmail') ?? '',
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'notes': _notesController.text.trim(),
          'items': cartState.items.map((item) => item.toOrderMap()).toList(),
          'subtotal': cartState.subtotal,
          'discountCode': cartState.discountCode,
          'discountPercent': cartState.discountPercent,
          'discountAmount': cartState.discountAmount,
          'totalPrice': cartState.totalPrice,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      final shortOrderId = orderRef.id.length > 8
          ? orderRef.id.substring(0, 8).toUpperCase()
          : orderRef.id.toUpperCase();

      final customerName = _nameController.text.trim();
      final customerEmail =
          user?.email ?? SharedPrefsHelper.getData(key: 'userEmail') ?? '';

      // Create in-app notification for the customer (non-fatal)
      if (user != null) {
        try {
          await firestore
              .collection('users')
              .doc(user.uid)
              .collection('notifications')
              .add({
            'orderId': orderRef.id,
            'title': 'Order #$shortOrderId received',
            'message': 'Your order has been received and is now pending.',
            'type': 'order_created',
            'isRead': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('Notification write warning: $e');
        }
      }

      // Send confirmation email via Google Apps Script (safe / non-blocking)
      EmailService.sendOrderEmail(
        to: customerEmail,
        customerName: customerName,
        orderId: shortOrderId,
        status: 'pending',
        type: 'order_created',
        totalPrice: cartState.totalPrice,
      );

      cartCubit.clearCart();

      if (!mounted) return;
      setState(() => _isPlacingOrder = false);

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: _backgroundColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    color: _primaryLightColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: _primaryColor,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Order Placed!',
                  style: TextStyle(
                    fontFamily: 'Open Sans',
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                    color: _textColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your order #$shortOrderId has been received and is now pending.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 14,
                    color: _subtitleColor,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 44,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(40),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPlacingOrder = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('$e'.replaceFirst('Exception: ', '')),
            backgroundColor: _dangerColor,
          ),
        );
    }
  }

  InputDecoration _inputDecoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        color: _subtitleColor,
      ),
      hintStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        color: _subtitleColor,
      ),
      filled: true,
      fillColor: _fieldFillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _primaryColor),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _dangerColor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartState = context.watch<CartCubit>().state;

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: _textColor,
        title: const Text(
          'Checkout',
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Delivery Details',
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: _textColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameController,
                      enabled: !_isPlacingOrder,
                      decoration:
                          _inputDecoration('Full Name *', 'Your full name'),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Full name is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      enabled: !_isPlacingOrder,
                      keyboardType: TextInputType.phone,
                      decoration:
                          _inputDecoration('Phone Number *', '01xxxxxxxxx'),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Phone number is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressController,
                      enabled: !_isPlacingOrder,
                      maxLines: 2,
                      decoration: _inputDecoration(
                        'Delivery Address *',
                        'Street, city, building, apartment...',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Delivery address is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesController,
                      enabled: !_isPlacingOrder,
                      maxLines: 2,
                      decoration: _inputDecoration(
                        'Notes (Optional)',
                        'Any delivery instructions...',
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Order Summary',
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: _textColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _fieldFillColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _borderColor),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Items',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 14,
                                  color: _subtitleColor,
                                ),
                              ),
                              Text(
                                '${cartState.totalItems}',
                                style: const TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: _textColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Subtotal',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 14,
                                  color: _subtitleColor,
                                ),
                              ),
                              Text(
                                _formatPrice(cartState.subtotal),
                                style: const TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: _textColor,
                                ),
                              ),
                            ],
                          ),
                          if (cartState.discountAmount > 0) ...[
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Discount (${cartState.discountCode})',
                                  style: const TextStyle(
                                    fontFamily: 'Roboto',
                                    fontSize: 14,
                                    color: _subtitleColor,
                                  ),
                                ),
                                Text(
                                  '-${_formatPrice(cartState.discountAmount)}',
                                  style: const TextStyle(
                                    fontFamily: 'Open Sans',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: _successColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: _borderColor),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: _textColor,
                                ),
                              ),
                              Text(
                                _formatPrice(cartState.totalPrice),
                                style: const TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                  color: _primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 48,
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isPlacingOrder ? null : _placeOrder,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(48),
                          ),
                        ),
                        child: _isPlacingOrder
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'Place Order',
                                style: TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
