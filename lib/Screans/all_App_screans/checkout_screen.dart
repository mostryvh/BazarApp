import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/Widget/app_bar_settings_actions.dart';
import 'package:flutter_application_1/core/Widget/main_navigation_bar.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/helpers/email_service.dart';
import 'package:flutter_application_1/core/helpers/image_picker_error_helper.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CheckoutScreen extends StatefulWidget {
  final bool showBottomNavigationBar;

  const CheckoutScreen({super.key, this.showBottomNavigationBar = false});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  Color get _primaryColor => Theme.of(context).colorScheme.primary;
  Color get _primaryLightColor =>
      Theme.of(context).brightness == Brightness.dark
      ? Theme.of(context).colorScheme.surfaceContainerHighest
      : const Color(0xFFF3F0FA);
  Color get _backgroundColor => Theme.of(context).colorScheme.surface;
  Color get _fieldFillColor =>
      Theme.of(context).colorScheme.surfaceContainerLow;
  Color get _borderColor => Theme.of(context).dividerColor;
  Color get _textColor => Theme.of(context).colorScheme.onSurface;
  Color get _subtitleColor => Theme.of(context).colorScheme.onSurfaceVariant;
  static const Color _dangerColor = Color(0xFFEF5A56);
  static const Color _successColor = Color(0xFF1E8E4E);
  static const String _cloudName = 'gibdzo1t';
  static const String _uploadPreset = 'bazar_profile';

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  bool _isPlacingOrder = false;
  bool _isUploadingProof = false;
  bool _isLoadingPaymentSettings = true;
  bool _cashOnDeliveryEnabled = true;
  bool _vodafoneCashEnabled = false;
  bool _instaPayEnabled = false;
  String _walletNumber = '';
  String _walletOwner = '';
  String _instaPayHandle = '';
  String _instaPayLink = '';
  double _defaultShippingFee = 0;
  double? _freeShippingThreshold;
  Map<String, double> _governorateShippingFees = {};
  String? _selectedGovernorate;
  String? _selectedPaymentMethod;
  String? _paymentSettingsError;
  String? _paymentProofError;
  Uint8List? _paymentProofBytes;
  String _paymentProofFileName = 'payment_receipt.jpg';
  String _paymentProofUrl = '';

  @override
  void initState() {
    super.initState();
    _prefillUserInfo();
    _loadPaymentShippingSettings();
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

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  double _parseAmount(dynamic value, {double fallback = 0}) {
    final parsed = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    if (parsed == null || !parsed.isFinite || parsed < 0) return fallback;
    return parsed;
  }

  double? _parseOptionalAmount(dynamic value) {
    if (value == null) return null;
    final parsed = value is num
        ? value.toDouble()
        : double.tryParse(value.toString());
    if (parsed == null || !parsed.isFinite || parsed < 0) return null;
    return parsed;
  }

  Future<void> _loadPaymentShippingSettings() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('settings')
          .doc('payment_shipping')
          .get();
      final data = snapshot.data() ?? <String, dynamic>{};
      final vodafone = _asMap(data['vodafoneCash']);
      final instaPay = _asMap(data['instaPay']);
      final fees = <String, double>{};
      for (final entry in _asMap(data['governorateShippingFees']).entries) {
        final name = entry.key.trim();
        if (name.isNotEmpty) fees[name] = _parseAmount(entry.value);
      }
      final cashOnDeliveryEnabled = data['cashOnDeliveryEnabled'] != false;
      final vodafoneCashEnabled = vodafone['enabled'] == true;
      final instaPayEnabled = instaPay['enabled'] == true;
      final enabledMethods = <String>[
        if (cashOnDeliveryEnabled) 'cod',
        if (vodafoneCashEnabled) 'vodafone_cash',
        if (instaPayEnabled) 'instapay',
      ];
      final currentGovernorate = _selectedGovernorate;
      final currentPaymentMethod = _selectedPaymentMethod;
      if (!mounted) return;
      setState(() {
        _cashOnDeliveryEnabled = cashOnDeliveryEnabled;
        _vodafoneCashEnabled = vodafoneCashEnabled;
        _instaPayEnabled = instaPayEnabled;
        _walletNumber = (vodafone['walletNumber']?.toString() ?? '').trim();
        _walletOwner = (vodafone['accountName']?.toString() ?? '').trim();
        _instaPayHandle = (instaPay['handle']?.toString() ?? '').trim();
        _instaPayLink = (instaPay['paymentLink']?.toString() ?? '').trim();
        _defaultShippingFee = _parseAmount(data['defaultShippingFee']);
        _freeShippingThreshold = _parseOptionalAmount(
          data['freeShippingThreshold'],
        );
        _governorateShippingFees = fees;
        _selectedGovernorate = fees.containsKey(currentGovernorate)
            ? currentGovernorate
            : (fees.keys.isEmpty ? 'Other' : fees.keys.first);
        _selectedPaymentMethod = enabledMethods.contains(currentPaymentMethod)
            ? currentPaymentMethod
            : (enabledMethods.isEmpty ? null : enabledMethods.first);
        _isLoadingPaymentSettings = false;
        _paymentSettingsError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingPaymentSettings = false;
        _paymentSettingsError =
            'Could not load payment and shipping settings: $error';
      });
    }
  }

  List<String> get _governorateOptions {
    final options = _governorateShippingFees.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    if (!options.any((name) => name.toLowerCase() == 'other')) {
      options.add('Other');
    }
    return options;
  }

  List<String> get _enabledPaymentMethods => [
    if (_cashOnDeliveryEnabled) 'cod',
    if (_vodafoneCashEnabled) 'vodafone_cash',
    if (_instaPayEnabled) 'instapay',
  ];

  String _paymentMethodLabel(String method) {
    switch (method) {
      case 'cod':
        return 'Cash on Delivery';
      case 'vodafone_cash':
        return 'Vodafone Cash';
      case 'instapay':
        return 'InstaPay';
      default:
        return method;
    }
  }

  double _shippingFee(double subtotal) {
    final threshold = _freeShippingThreshold;
    if (threshold != null && subtotal >= threshold) {
      return 0;
    }
    final governorate = _selectedGovernorate;
    if (governorate != null &&
        _governorateShippingFees.containsKey(governorate)) {
      return _governorateShippingFees[governorate]!;
    }
    return _defaultShippingFee;
  }

  String get _paymentRecipientDetails {
    switch (_selectedPaymentMethod) {
      case 'vodafone_cash':
        return _walletNumber;
      case 'instapay':
        return _instaPayHandle;
      default:
        return '';
    }
  }

  Future<void> _copyPaymentDetails() async {
    final details = _paymentRecipientDetails;
    if (details.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: details));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Payment details copied.'),
          backgroundColor: _primaryColor,
        ),
      );
  }

  Future<void> _pickAndUploadPaymentProof() async {
    try {
      final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (pickedFile == null) return;
      final bytes = await pickedFile.readAsBytes();
      if (!mounted) return;
      setState(() {
        _isUploadingProof = true;
        _paymentProofError = null;
        _paymentProofBytes = bytes;
        _paymentProofFileName = pickedFile.name.isEmpty
            ? 'payment_receipt.jpg'
            : pickedFile.name;
        _paymentProofUrl = '';
      });

      final request =
          http.MultipartRequest(
              'POST',
              Uri.parse(
                'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
              ),
            )
            ..fields['upload_preset'] = _uploadPreset
            ..files.add(
              http.MultipartFile.fromBytes(
                'file',
                bytes,
                filename: _paymentProofFileName,
              ),
            );
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      if (response.statusCode != 200) {
        throw Exception(
          'Receipt upload failed (${response.statusCode}). Please try again.',
        );
      }
      final decoded = jsonDecode(responseBody);
      final url = decoded is Map<String, dynamic>
          ? decoded['secure_url'] as String?
          : null;
      if (url == null || url.trim().isEmpty) {
        throw Exception('Cloudinary did not return the receipt URL.');
      }
      if (!mounted) return;
      setState(() {
        _paymentProofUrl = url.trim();
        _isUploadingProof = false;
      });
    } catch (error) {
      if (!mounted) return;
      final message = ImagePickerErrorHelper.message(
        error,
        fallback: 'Could not upload payment receipt',
      );
      setState(() {
        _isUploadingProof = false;
        _paymentProofUrl = '';
        _paymentProofError = message;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  String _formatPrice(double value) {
    return value == value.roundToDouble()
        ? '\$${value.toStringAsFixed(0)}'
        : '\$${value.toStringAsFixed(2)}';
  }

  Future<void> _placeOrder() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_isLoadingPaymentSettings || _paymentSettingsError != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Payment settings are not ready. Please retry.'),
            backgroundColor: _dangerColor,
          ),
        );
      return;
    }
    final paymentMethod = _selectedPaymentMethod;
    if (paymentMethod == null ||
        !_enabledPaymentMethods.contains(paymentMethod)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Select an available payment method.'),
            backgroundColor: _dangerColor,
          ),
        );
      return;
    }
    final requiresProof = paymentMethod != 'cod';
    if (requiresProof && _paymentProofUrl.isEmpty) {
      setState(() {
        _paymentProofError =
            'Upload the transfer receipt before placing the order.';
      });
      return;
    }

    final cartCubit = context.read<CartCubit>();
    final cartState = cartCubit.state;
    if (cartState.items.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Your cart is empty.'),
            backgroundColor: _dangerColor,
          ),
        );
      return;
    }

    final shippingFee = _shippingFee(cartState.subtotal);
    final totalPrice = cartState.totalPrice + shippingFee;
    final paymentStatus = paymentMethod == 'cod' ? 'unpaid' : 'under_review';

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
          'governorate': _selectedGovernorate ?? '',
          'shippingFee': shippingFee,
          'totalPrice': totalPrice,
          'paymentMethod': paymentMethod,
          'paymentStatus': paymentStatus,
          'paymentProofUrl': requiresProof ? _paymentProofUrl : '',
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
                'message':
                    'Your order has been received and is now pending. Payment: ${_paymentMethodLabel(paymentMethod)}.',
                'type': 'order_created',
                'isRead': false,
                'createdAt': FieldValue.serverTimestamp(),
              });
        } catch (e) {
          debugPrint('Notification write warning: $e');
        }
      }

      // Send confirmation email via Google Apps Script (safe / non-blocking)
      unawaited(
        EmailService.sendOrderEmail(
          to: customerEmail,
          customerName: customerName,
          orderId: shortOrderId,
          status: 'pending',
          type: 'order_created',
          totalPrice: totalPrice,
          paymentMethod: paymentMethod,
          paymentStatus: paymentStatus,
          paymentProofUrl: requiresProof ? _paymentProofUrl : '',
          shippingFee: shippingFee,
        ),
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
                  decoration: BoxDecoration(
                    color: _primaryLightColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: _primaryColor,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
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
                  style: TextStyle(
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
                    child: Text(
                      'Done',
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onPrimary,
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
      labelStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        color: _subtitleColor,
      ),
      hintStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        color: _subtitleColor,
      ),
      filled: true,
      fillColor: _fieldFillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: _primaryColor),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: _dangerColor),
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
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? BackButton(color: Theme.of(context).colorScheme.onSurface)
            : null,
        title: Text(
          'Checkout',
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: _textColor,
          ),
        ),
        actions: const [AppBarSettingsActions()],
        bottom: PreferredSize(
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
                    Text(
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
                      decoration: _inputDecoration(
                        'Full Name *',
                        'Your full name',
                      ),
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
                      decoration: _inputDecoration(
                        'Phone Number *',
                        '01xxxxxxxxx',
                      ),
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
                    DropdownButtonFormField<String>(
                      initialValue: _selectedGovernorate,
                      decoration: _inputDecoration(
                        'Governorate *',
                        'Select your governorate',
                      ),
                      items: _governorateOptions
                          .map(
                            (governorate) => DropdownMenuItem<String>(
                              value: governorate,
                              child: Text(governorate),
                            ),
                          )
                          .toList(),
                      onChanged: _isPlacingOrder || _isLoadingPaymentSettings
                          ? null
                          : (value) =>
                                setState(() => _selectedGovernorate = value),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Select a governorate'
                          : null,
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
                    Text(
                      'Payment Method',
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: _textColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_isLoadingPaymentSettings)
                      LinearProgressIndicator(color: _primaryColor)
                    else if (_paymentSettingsError != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _dangerColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _paymentSettingsError!,
                              style: TextStyle(color: _dangerColor),
                            ),
                            TextButton(
                              onPressed: _loadPaymentShippingSettings,
                              child: Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    else if (_enabledPaymentMethods.isEmpty)
                      Text(
                        'No payment methods are currently available.',
                        style: TextStyle(color: _dangerColor),
                      )
                    else
                      DropdownButtonFormField<String>(
                        initialValue: _selectedPaymentMethod,
                        decoration: _inputDecoration(
                          'Choose payment method',
                          'Select a payment method',
                        ),
                        items: _enabledPaymentMethods
                            .map(
                              (method) => DropdownMenuItem<String>(
                                value: method,
                                child: Text(_paymentMethodLabel(method)),
                              ),
                            )
                            .toList(),
                        onChanged: _isPlacingOrder
                            ? null
                            : (value) => setState(
                                () => _selectedPaymentMethod = value,
                              ),
                        validator: (value) =>
                            value == null ? 'Select a payment method' : null,
                      ),
                    if (_selectedPaymentMethod == 'vodafone_cash' ||
                        _selectedPaymentMethod == 'instapay') ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _primaryLightColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selectedPaymentMethod == 'vodafone_cash'
                                  ? 'Wallet: ${_walletNumber.isEmpty ? 'Not configured' : _walletNumber}'
                                  : 'InstaPay: ${_instaPayHandle.isEmpty ? 'Not configured' : _instaPayHandle}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _textColor,
                              ),
                            ),
                            if (_selectedPaymentMethod == 'vodafone_cash' &&
                                _walletOwner.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Account holder: $_walletOwner',
                                style: TextStyle(color: _subtitleColor),
                              ),
                            ],
                            if (_selectedPaymentMethod == 'instapay' &&
                                _instaPayLink.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              SelectableText(
                                'Payment link: $_instaPayLink',
                                style: TextStyle(color: _primaryColor),
                              ),
                            ],
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: _paymentRecipientDetails.isEmpty
                                    ? null
                                    : _copyPaymentDetails,
                                icon: Icon(Icons.copy_rounded),
                                label: Text('Copy'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _isPlacingOrder || _isUploadingProof
                            ? null
                            : _pickAndUploadPaymentProof,
                        icon: Icon(
                          Icons.upload_file_outlined,
                          color: _primaryColor,
                        ),
                        label: Text(
                          _isUploadingProof
                              ? 'Uploading receipt...'
                              : _paymentProofUrl.isNotEmpty
                              ? 'Replace receipt image'
                              : 'Upload transfer receipt *',
                        ),
                      ),
                      if (_paymentProofBytes != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            _paymentProofBytes!,
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ],
                      if (_paymentProofUrl.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Receipt uploaded successfully.',
                          style: TextStyle(color: _successColor),
                        ),
                      ],
                      if (_paymentProofError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          _paymentProofError!,
                          style: TextStyle(color: _dangerColor),
                        ),
                      ],
                    ],
                    const SizedBox(height: 24),
                    Text(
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
                              Text(
                                'Items',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 14,
                                  color: _subtitleColor,
                                ),
                              ),
                              Text(
                                '${cartState.totalItems}',
                                style: TextStyle(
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
                              Text(
                                'Subtotal',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 14,
                                  color: _subtitleColor,
                                ),
                              ),
                              Text(
                                _formatPrice(cartState.subtotal),
                                style: TextStyle(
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
                              Text(
                                'Shipping',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 14,
                                  color: _subtitleColor,
                                ),
                              ),
                              Text(
                                _formatPrice(_shippingFee(cartState.subtotal)),
                                style: TextStyle(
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
                                  style: TextStyle(
                                    fontFamily: 'Roboto',
                                    fontSize: 14,
                                    color: _subtitleColor,
                                  ),
                                ),
                                Text(
                                  '-${_formatPrice(cartState.discountAmount)}',
                                  style: TextStyle(
                                    fontFamily: 'Open Sans',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: _successColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: _borderColor),
                          ),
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
                                _formatPrice(
                                  cartState.totalPrice +
                                      _shippingFee(cartState.subtotal),
                                ),
                                style: TextStyle(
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
                        onPressed:
                            _isPlacingOrder ||
                                _isUploadingProof ||
                                _isLoadingPaymentSettings ||
                                _paymentSettingsError != null
                            ? null
                            : _placeOrder,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(48),
                          ),
                        ),
                        child: _isPlacingOrder
                            ? SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimary,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                'Place Order',
                                style: TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimary,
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
      bottomNavigationBar: widget.showBottomNavigationBar
          ? const MainNavigationBar(currentIndex: 2)
          : null,
    );
  }
}
