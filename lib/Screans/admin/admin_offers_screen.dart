import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class AdminOffersScreen extends StatefulWidget {
  const AdminOffersScreen({super.key});

  @override
  State<AdminOffersScreen> createState() => _AdminOffersScreenState();
}

class _AdminOffersScreenState extends State<AdminOffersScreen> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _backgroundColor = Color(0xFFFFFFFF);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);
  static const Color _dangerColor = Color(0xFFEF5A56);
  static const Color _activeBgColor = Color(0xFFE8F7EE);
  static const Color _activeTextColor = Color(0xFF1E8E4E);

  String _role = 'user';
  List<String> _permissions = [];
  bool _isCheckingAccess = true;

  bool get _canManageOffers =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('offers'));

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

  num _parseDiscount(dynamic value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatDiscount(num value) {
    return value == value.roundToDouble()
        ? '${value.toInt()}% OFF'
        : '${value.toStringAsFixed(1)}% OFF';
  }

  void _openOfferForm({String? docId, Map<String, dynamic>? initialData}) {
    if (!_canManageOffers) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _OfferFormSheet(
        docId: docId,
        initialData: initialData,
        onSaved: (message) {
          if (!mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(message),
                backgroundColor: _primaryColor,
              ),
            );
        },
      ),
    );
  }

  Future<void> _toggleOfferStatus({
    required String docId,
    required bool newValue,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('offers').doc(docId).update({
        'isActive': newValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to update offer status: $e'),
            backgroundColor: _dangerColor,
          ),
        );
    }
  }

  Future<void> _confirmDelete({
    required String docId,
    required String title,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete Offer',
            style: TextStyle(
              fontFamily: 'Open Sans',
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: _textColor,
            ),
          ),
          content: Text(
            'Are you sure you want to delete "$title"?',
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 14,
              color: _textColor,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w600,
                  color: _primaryColor,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _dangerColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Delete',
                style: TextStyle(
                  fontFamily: 'Open Sans',
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance.collection('offers').doc(docId).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Offer deleted successfully'),
            backgroundColor: _primaryColor,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to delete offer: $e'),
            backgroundColor: _dangerColor,
          ),
        );
    }
  }

  Widget _buildBannerImage(String imageUrl) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
      child: Container(
        height: 120,
        width: double.infinity,
        color: _primaryLightColor,
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.local_offer_outlined,
                  color: _primaryColor,
                  size: 36,
                ),
              )
            : const Icon(
                Icons.local_offer_outlined,
                color: _primaryColor,
                size: 36,
              ),
      ),
    );
  }

  Widget _buildStatusBadge(bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isActive ? _activeBgColor : const Color(0xFFF3F3F3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: TextStyle(
          fontFamily: 'Roboto',
          fontWeight: FontWeight.w600,
          fontSize: 11,
          color: isActive ? _activeTextColor : const Color(0xFF777777),
        ),
      ),
    );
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
          'Manage Offers',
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
      floatingActionButton: (!showLoadingAccess && _canManageOffers)
          ? FloatingActionButton.extended(
              onPressed: () => _openOfferForm(),
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text(
                'Add Offer',
                style: TextStyle(
                  fontFamily: 'Open Sans',
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: showLoadingAccess
            ? const Center(
                child: CircularProgressIndicator(color: _primaryColor),
              )
            : !_canManageOffers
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
                            'You do not have permission to manage offers.',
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
                      constraints: const BoxConstraints(maxWidth: 700),
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('offers')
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
                                  'Could not load offers. Please try again.',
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

                          if (docs.isEmpty) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.discount_outlined,
                                      size: 48,
                                      color: _subtitleColor,
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'No offers yet. Tap "Add Offer" to create one.',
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
                            );
                          }

                          return ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
                            itemCount: docs.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) {
                              final doc = docs[index];
                              final data =
                                  doc.data() as Map<String, dynamic>? ?? {};
                              final title =
                                  (data['title'] as String? ?? '').trim();
                              final code =
                                  (data['code'] as String? ?? '').trim();
                              final description =
                                  (data['description'] as String? ?? '').trim();
                              final imageUrl =
                                  (data['imageUrl'] as String? ?? '').trim();
                              final discount =
                                  _parseDiscount(data['discountPercent']);
                              final isActive = data['isActive'] != false;

                              return Container(
                                decoration: BoxDecoration(
                                  color: _backgroundColor,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _borderColor),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.02),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Stack(
                                      children: [
                                        _buildBannerImage(imageUrl),
                                        Positioned(
                                          top: 10,
                                          right: 10,
                                          child: _buildStatusBadge(isActive),
                                        ),
                                      ],
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      title.isNotEmpty
                                                          ? title
                                                          : 'Untitled Offer',
                                                      style: const TextStyle(
                                                        fontFamily: 'Open Sans',
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 16,
                                                        color: _textColor,
                                                      ),
                                                    ),
                                                    if (description
                                                        .isNotEmpty) ...[
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        description,
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontFamily: 'Roboto',
                                                          fontSize: 13,
                                                          color: _subtitleColor,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Switch(
                                                value: isActive,
                                                activeThumbColor: _primaryColor,
                                                onChanged: (value) =>
                                                    _toggleOfferStatus(
                                                  docId: doc.id,
                                                  newValue: value,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Wrap(
                                                  spacing: 8,
                                                  runSpacing: 6,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 10,
                                                        vertical: 4,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: _primaryColor,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      child: Text(
                                                        _formatDiscount(
                                                          discount,
                                                        ),
                                                        style: const TextStyle(
                                                          fontFamily: 'Roboto',
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 12,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    ),
                                                    if (code.isNotEmpty)
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 10,
                                                          vertical: 4,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color:
                                                              _primaryLightColor,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(8),
                                                          border: Border.all(
                                                            color: _primaryColor
                                                                .withValues(
                                                              alpha: 0.3,
                                                            ),
                                                          ),
                                                        ),
                                                        child: Text(
                                                          'Code: $code',
                                                          style:
                                                              const TextStyle(
                                                            fontFamily:
                                                                'Roboto',
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            fontSize: 12,
                                                            color:
                                                                _primaryColor,
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Edit offer',
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  color: _primaryColor,
                                                  size: 20,
                                                ),
                                                onPressed: () => _openOfferForm(
                                                  docId: doc.id,
                                                  initialData: data,
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Delete offer',
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: _dangerColor,
                                                  size: 20,
                                                ),
                                                onPressed: () => _confirmDelete(
                                                  docId: doc.id,
                                                  title: title.isNotEmpty
                                                      ? title
                                                      : 'Untitled Offer',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
      ),
    );
  }
}

class _OfferFormSheet extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? initialData;
  final ValueChanged<String> onSaved;

  const _OfferFormSheet({
    required this.docId,
    required this.initialData,
    required this.onSaved,
  });

  @override
  State<_OfferFormSheet> createState() => _OfferFormSheetState();
}

class _OfferFormSheetState extends State<_OfferFormSheet> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _fieldFillColor = Color(0xFFF9F9F9);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);
  static const Color _dangerColor = Color(0xFFEF5A56);

  static const String _cloudName = 'gibdzo1t';
  static const String _uploadPreset = 'bazar_profile';

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  late final TextEditingController _titleController;
  late final TextEditingController _discountController;
  late final TextEditingController _codeController;
  late final TextEditingController _descriptionController;

  bool _isActive = true;
  Uint8List? _selectedImageBytes;
  String _selectedImageName = 'offer_banner.jpg';
  String _existingImageUrl = '';
  bool _isSaving = false;
  String? _formError;

  bool get _isEditing => widget.docId != null;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    _titleController =
        TextEditingController(text: (data?['title'] as String? ?? '').trim());
    _discountController = TextEditingController(
      text: data?['discountPercent'] != null ? '${data!['discountPercent']}' : '',
    );
    _codeController =
        TextEditingController(text: (data?['code'] as String? ?? '').trim());
    _descriptionController = TextEditingController(
      text: (data?['description'] as String? ?? '').trim(),
    );
    _isActive = data?['isActive'] != false;
    _existingImageUrl = (data?['imageUrl'] as String? ?? '').trim();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _discountController.dispose();
    _codeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickBannerImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 1200,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = picked.name;
        _formError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _formError = 'Failed to pick image: $e';
      });
    }
  }

  Future<String> _uploadToCloudinary(Uint8List bytes, String fileName) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final secureUrl = decoded['secure_url'] as String?;
      if (secureUrl == null || secureUrl.isEmpty) {
        throw Exception('Cloudinary did not return an image URL.');
      }
      return secureUrl;
    } else {
      throw Exception(
        'Image upload failed (${response.statusCode}). Please try again.',
      );
    }
  }

  Future<void> _saveOffer() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _formError = null;
    });

    try {
      String finalImageUrl = _existingImageUrl;
      if (_selectedImageBytes != null) {
        finalImageUrl = await _uploadToCloudinary(
          _selectedImageBytes!,
          _selectedImageName,
        );
      }

      final discount = num.parse(_discountController.text.trim());

      final payload = <String, dynamic>{
        'title': _titleController.text.trim(),
        'discountPercent': discount,
        'code': _codeController.text.trim().toUpperCase(),
        'description': _descriptionController.text.trim(),
        'isActive': _isActive,
        'imageUrl': finalImageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final offersRef = FirebaseFirestore.instance.collection('offers');
      if (_isEditing) {
        await offersRef.doc(widget.docId).update(payload);
      } else {
        payload['createdAt'] = FieldValue.serverTimestamp();
        await offersRef.add(payload);
      }

      if (!mounted) return;
      Navigator.pop(context);
      widget.onSaved(
        _isEditing ? 'Offer updated successfully' : 'Offer added successfully',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _formError = '$e'.replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _buildBannerPreview() {
    if (_selectedImageBytes != null) {
      return Image.memory(
        _selectedImageBytes!,
        height: 110,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    }
    if (_existingImageUrl.isNotEmpty) {
      return Image.network(
        _existingImageUrl,
        height: 110,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.local_offer_outlined,
          color: _primaryColor,
          size: 36,
        ),
      );
    }
    return const Icon(
      Icons.image_outlined,
      color: _primaryColor,
      size: 36,
    );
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
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 4,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing ? 'Edit Offer' : 'Add New Offer',
                  style: const TextStyle(
                    fontFamily: 'Open Sans',
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: _textColor,
                  ),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 110,
                    width: double.infinity,
                    color: _primaryLightColor,
                    child: _buildBannerPreview(),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : _pickBannerImage,
                    icon: const Icon(
                      Icons.upload_rounded,
                      size: 18,
                      color: _primaryColor,
                    ),
                    label: Text(
                      (_selectedImageBytes != null ||
                              _existingImageUrl.isNotEmpty)
                          ? 'Change Banner'
                          : 'Choose Banner',
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontWeight: FontWeight.w600,
                        color: _primaryColor,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _primaryColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _titleController,
                  enabled: !_isSaving,
                  decoration: _inputDecoration('Title *', 'e.g. Summer Sale'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Title is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _discountController,
                        enabled: !_isSaving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            _inputDecoration('Discount % *', '1 to 100'),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }
                          final parsed = num.tryParse(value.trim());
                          if (parsed == null || parsed < 1 || parsed > 100) {
                            return 'Enter 1 to 100';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _codeController,
                        enabled: !_isSaving,
                        textCapitalization: TextCapitalization.characters,
                        decoration:
                            _inputDecoration('Code (Optional)', 'e.g. BAZAR20'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !_isSaving,
                  maxLines: 2,
                  decoration: _inputDecoration(
                    'Description (Optional)',
                    'Offer details...',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: _isActive,
                  onChanged: _isSaving
                      ? null
                      : (value) => setState(() => _isActive = value),
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: _primaryColor,
                  title: const Text(
                    'Active',
                    style: TextStyle(
                      fontFamily: 'Open Sans',
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: _textColor,
                    ),
                  ),
                  subtitle: Text(
                    _isActive
                        ? 'Offer is visible and active'
                        : 'Offer is paused / hidden',
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 12,
                      color: _subtitleColor,
                    ),
                  ),
                ),
                if (_formError != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _dangerColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _dangerColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      _formError!,
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 13,
                        color: _dangerColor,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveOffer,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(48),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            _isEditing ? 'Save Changes' : 'Add Offer',
                            style: const TextStyle(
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
    );
  }
}
