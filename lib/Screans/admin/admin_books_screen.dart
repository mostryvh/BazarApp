import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:flutter_application_1/core/helpers/image_picker_error_helper.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class AdminBooksScreen extends StatefulWidget {
  const AdminBooksScreen({super.key});

  @override
  State<AdminBooksScreen> createState() => _AdminBooksScreenState();
}

class _AdminBooksScreenState extends State<AdminBooksScreen> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _backgroundColor = Color(0xFFFFFFFF);
  static const Color _fieldFillColor = Color(0xFFF9F9F9);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);
  static const Color _dangerColor = Color(0xFFEF5A56);

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _role = 'user';
  List<String> _permissions = [];
  bool _isCheckingAccess = true;

  bool get _canManageBooks =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('books'));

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

  double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatPrice(double price) {
    return price == price.roundToDouble()
        ? '\$${price.toStringAsFixed(0)}'
        : '\$${price.toStringAsFixed(2)}';
  }

  void _openBookForm({String? docId, Map<String, dynamic>? initialData}) {
    if (!_canManageBooks) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _BookFormSheet(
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
            'Delete Book',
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
      await FirebaseFirestore.instance.collection('books').doc(docId).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Book deleted successfully'),
            backgroundColor: _primaryColor,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to delete book: $e'),
            backgroundColor: _dangerColor,
          ),
        );
    }
  }

  Widget _buildCoverThumbnail(String coverUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 60,
        height: 82,
        color: _primaryLightColor,
        child: coverUrl.isNotEmpty
            ? Image.network(
                coverUrl,
                width: 60,
                height: 82,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.menu_book_rounded,
                  color: _primaryColor,
                  size: 28,
                ),
              )
            : const Icon(
                Icons.menu_book_rounded,
                color: _primaryColor,
                size: 28,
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
          'Manage Books',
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
      floatingActionButton: (!showLoadingAccess && _canManageBooks)
          ? FloatingActionButton.extended(
              onPressed: () => _openBookForm(),
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text(
                'Add Book',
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
            : !_canManageBooks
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
                        'You do not have permission to manage books.',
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
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value.trim().toLowerCase();
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Search by title or author...',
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
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('books')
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
                                    'Could not load books. Please try again.',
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

                            // Sort newest first safely even if createdAt is missing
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
                              if (_searchQuery.isEmpty) return true;
                              final data =
                                  doc.data() as Map<String, dynamic>? ?? {};
                              final title = (data['title'] as String? ?? '')
                                  .toLowerCase();
                                  final author =
                                      (data['author'] as String? ?? '')
                                  .toLowerCase();
                              return title.contains(_searchQuery) ||
                                  author.contains(_searchQuery);
                            }).toList();

                            if (filteredDocs.isEmpty) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.menu_book_outlined,
                                        size: 48,
                                        color: _subtitleColor,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        _searchQuery.isEmpty
                                            ? 'No books yet. Tap "Add Book" to create one.'
                                            : 'No matching books found.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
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
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 4, 20, 96),
                              itemCount: filteredDocs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final doc = filteredDocs[index];
                                final data =
                                        doc.data() as Map<String, dynamic>? ??
                                            {};
                                    final title =
                                        (data['title'] as String? ?? '').trim();
                                    final author =
                                        (data['author'] as String? ?? '')
                                    .trim();
                                    final category =
                                        (data['category'] as String? ?? '')
                                    .trim();
                                final coverUrl =
                                        (data['coverUrl'] as String? ?? '')
                                            .trim();
                                final price = _parseDouble(data['price']);
                                final stock = _parseInt(data['stock']);

                                return Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _backgroundColor,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: _borderColor),
                                    boxShadow: [
                                      BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.02),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildCoverThumbnail(coverUrl),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title.isNotEmpty
                                                  ? title
                                                  : 'Untitled Book',
                                              maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: 'Open Sans',
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                                color: _textColor,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              author.isNotEmpty
                                                  ? author
                                                  : 'Unknown Author',
                                              maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: 'Roboto',
                                                fontSize: 13,
                                                color: _subtitleColor,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  _formatPrice(price),
                                                  style: const TextStyle(
                                                    fontFamily: 'Open Sans',
                                                        fontWeight:
                                                            FontWeight.w700,
                                                    fontSize: 14,
                                                    color: _primaryColor,
                                                  ),
                                                ),
                                                if (category.isNotEmpty)
                                                  Container(
                                                    padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 8,
                                                          vertical: 2,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color:
                                                              _primaryLightColor,
                                                      borderRadius:
                                                              BorderRadius
                                                                  .circular(8),
                                                    ),
                                                    child: Text(
                                                      category,
                                                          style:
                                                              const TextStyle(
                                                            fontFamily:
                                                                'Roboto',
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                            color:
                                                                _primaryColor,
                                                      ),
                                                    ),
                                                  ),
                                                Text(
                                                  'Stock: $stock',
                                                  style: const TextStyle(
                                                    fontFamily: 'Roboto',
                                                    fontSize: 12,
                                                    color: _subtitleColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: 'Edit book',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              color: _primaryColor,
                                              size: 20,
                                            ),
                                            onPressed: () => _openBookForm(
                                              docId: doc.id,
                                              initialData: data,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Delete book',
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
                                                  : 'Untitled Book',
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

class _BookFormOptions {
  final List<String> categories;
  final List<String> authors;

  const _BookFormOptions({required this.categories, required this.authors});
}

class _BookFormSheet extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? initialData;
  final ValueChanged<String> onSaved;

  const _BookFormSheet({
    required this.docId,
    required this.initialData,
    required this.onSaved,
  });

  @override
  State<_BookFormSheet> createState() => _BookFormSheetState();
}

class _BookFormSheetState extends State<_BookFormSheet> {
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
  late final TextEditingController _priceController;
  late final TextEditingController _discountPriceController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _stockController;
  late Future<_BookFormOptions> _optionsFuture;
  String _selectedAuthor = '';
  String _selectedCategory = '';
  bool _isTopOfWeek = false;
  bool _isBestVendor = false;

  Uint8List? _selectedImageBytes;
  String _selectedImageName = 'book_cover.jpg';
  String _existingCoverUrl = '';
  bool _isSaving = false;
  String? _formError;

  bool get _isEditing => widget.docId != null;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    _optionsFuture = _loadOptions();
    _titleController = TextEditingController(
      text: (data?['title'] as String? ?? '').trim(),
    );
    _selectedAuthor = (data?['author'] as String? ?? '').trim();
    _priceController = TextEditingController(
      text: data?['price'] != null ? '${data!['price']}' : '',
    );
    _selectedCategory = (data?['category'] as String? ?? '').trim();
    _discountPriceController = TextEditingController(
      text: data?['discountPrice']?.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: (data?['description'] as String? ?? '').trim(),
    );
    _stockController = TextEditingController(
      text: data?['stock'] != null ? '${data!['stock']}' : '0',
    );
    _isTopOfWeek = data?['isTopOfWeek'] == true;
    _isBestVendor = data?['isBestVendor'] == true;
    _existingCoverUrl = (data?['coverUrl'] as String? ?? '').trim();
  }

  Future<_BookFormOptions> _loadOptions() async {
    final results = await Future.wait<QuerySnapshot<Map<String, dynamic>>>([
      FirebaseFirestore.instance.collection('categories').get(),
      FirebaseFirestore.instance.collection('authors').get(),
    ]);

    List<String> namesFrom(QuerySnapshot<Map<String, dynamic>> snapshot) {
      final names = <String>[];
      final seen = <String>{};
      for (final doc in snapshot.docs) {
        final name = (doc.data()['name']?.toString() ?? '').trim();
        if (name.isNotEmpty && seen.add(name.toLowerCase())) {
          names.add(name);
        }
      }
      names.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return names;
    }

    return _BookFormOptions(
      categories: namesFrom(results[0]),
      authors: namesFrom(results[1]),
    );
  }

  List<String> _includeLegacyOption(List<String> options, String selected) {
    if (selected.isEmpty ||
        options.any(
          (option) => option.toLowerCase() == selected.toLowerCase(),
        )) {
      return options;
    }
    return [...options, selected];
  }

  String? _resolveSelectedOption(List<String> options, String selected) {
    if (selected.isEmpty) return null;
    return options.firstWhere(
      (option) => option.toLowerCase() == selected.toLowerCase(),
      orElse: () => selected,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _discountPriceController.dispose();
    _descriptionController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _pickCoverImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 800,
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
      final message = ImagePickerErrorHelper.message(
        e,
        fallback: 'Failed to pick image',
      );
      setState(() {
        _formError = message;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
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

  Future<void> _saveBook() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _formError = null;
    });

    try {
      String finalCoverUrl = _existingCoverUrl;
      if (_selectedImageBytes != null) {
        finalCoverUrl = await _uploadToCloudinary(
          _selectedImageBytes!,
          _selectedImageName,
        );
      }

      final price = double.parse(_priceController.text.trim());
      final stock = int.parse(_stockController.text.trim());

      final payload = <String, dynamic>{
        'title': _titleController.text.trim(),
        'author': _selectedAuthor.trim(),
        'price': price,
        'category': _selectedCategory.trim(),
        'description': _descriptionController.text.trim(),
        'stock': stock,
        'coverUrl': finalCoverUrl,
        'isTopOfWeek': _isTopOfWeek,
        'isBestVendor': _isBestVendor,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      final discountPriceText = _discountPriceController.text.trim();
      if (discountPriceText.isNotEmpty) {
        payload['discountPrice'] = double.parse(discountPriceText);
      } else if (_isEditing) {
        payload['discountPrice'] = FieldValue.delete();
      }

      final booksRef = FirebaseFirestore.instance.collection('books');
      if (_isEditing) {
        await booksRef.doc(widget.docId).update(payload);
      } else {
        payload['createdAt'] = FieldValue.serverTimestamp();
        await booksRef.add(payload);
      }

      if (!mounted) return;
      Navigator.pop(context);
      widget.onSaved(
        _isEditing ? 'Book updated successfully' : 'Book added successfully',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _formError = '$e'.replaceFirst('Exception: ', '');
      });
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

  Widget _buildCoverPreview() {
    if (_selectedImageBytes != null) {
      return Image.memory(
        _selectedImageBytes!,
        width: 72,
        height: 96,
        fit: BoxFit.cover,
      );
    }
    if (_existingCoverUrl.isNotEmpty) {
      return Image.network(
        _existingCoverUrl,
        width: 72,
        height: 96,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.menu_book_rounded,
          color: _primaryColor,
          size: 32,
        ),
      );
    }
    return const Icon(
      Icons.image_outlined,
      color: _primaryColor,
      size: 32,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BookFormOptions>(
      future: _optionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 220,
            child: Center(
              child: CircularProgressIndicator(color: _primaryColor),
            ),
          );
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Could not load authors and categories: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _dangerColor),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => setState(() {
                    _optionsFuture = _loadOptions();
                  }),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final options = snapshot.requireData;
        final authors = _includeLegacyOption(options.authors, _selectedAuthor);
        final categories = _includeLegacyOption(
          options.categories,
          _selectedCategory,
        );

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
                      _isEditing ? 'Edit Book' : 'Add New Book',
                      style: const TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: _textColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 72,
                            height: 96,
                            color: _primaryLightColor,
                            child: _buildCoverPreview(),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Book Cover',
                                style: TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: _textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Uploads to Cloudinary (Web & Android)',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 12,
                                  color: _subtitleColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: _isSaving ? null : _pickCoverImage,
                                icon: const Icon(
                                  Icons.upload_rounded,
                                  size: 18,
                                  color: _primaryColor,
                                ),
                                label: Text(
                                  (_selectedImageBytes != null ||
                                          _existingCoverUrl.isNotEmpty)
                                      ? 'Change Cover'
                                      : 'Choose Cover',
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
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _titleController,
                      enabled: !_isSaving,
                  decoration: _inputDecoration('Title *', 'Enter book title'),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Title is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _resolveSelectedOption(
                        authors,
                        _selectedAuthor,
                      ),
                      items: authors
                          .map(
                            (author) => DropdownMenuItem<String>(
                              value: author,
                              child: Text(author),
                            ),
                          )
                          .toList(),
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _selectedAuthor = value);
                              }
                            },
                      decoration: _inputDecoration(
                        'Author *',
                        'Select an author',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Select an author';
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
                            controller: _priceController,
                            enabled: !_isSaving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                        decoration: _inputDecoration('Price *', 'e.g. 19.99'),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Price is required';
                              }
                              final parsed = double.tryParse(value.trim());
                              if (parsed == null || parsed <= 0) {
                                return 'Enter a positive number';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _stockController,
                            enabled: !_isSaving,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration('Stock *', 'e.g. 10'),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Stock is required';
                              }
                              final parsed = int.tryParse(value.trim());
                              if (parsed == null || parsed < 0) {
                                return 'Enter a whole number ≥ 0';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _resolveSelectedOption(
                        categories,
                        _selectedCategory,
                      ),
                      items: categories
                          .map(
                            (category) => DropdownMenuItem<String>(
                              value: category,
                              child: Text(category),
                            ),
                          )
                          .toList(),
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _selectedCategory = value);
                              }
                            },
                      decoration: _inputDecoration(
                        'Category *',
                        'Select a category',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Select a category';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _discountPriceController,
                      enabled: !_isSaving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _inputDecoration(
                        'Discount Price (Optional)',
                        'Leave blank for no discount',
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return null;
                        final discountPrice = double.tryParse(text);
                        final price = double.tryParse(
                          _priceController.text.trim(),
                        );
                        if (discountPrice == null ||
                            discountPrice <= 0 ||
                            (price != null && discountPrice >= price)) {
                          return 'Enter a positive price lower than the book price';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 4),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: _primaryColor,
                      title: const Text('Top of Week'),
                      value: _isTopOfWeek,
                      onChanged: _isSaving
                          ? null
                          : (value) =>
                                setState(() => _isTopOfWeek = value ?? false),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: _primaryColor,
                      title: const Text('Best Vendor'),
                      value: _isBestVendor,
                      onChanged: _isSaving
                          ? null
                          : (value) =>
                                setState(() => _isBestVendor = value ?? false),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _descriptionController,
                      enabled: !_isSaving,
                      maxLines: 3,
                      decoration: _inputDecoration(
                        'Description (Optional)',
                        'Short summary of the book...',
                      ),
                    ),
                    if (_formError != null) ...[
                      const SizedBox(height: 12),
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
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveBook,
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
                                _isEditing ? 'Save Changes' : 'Add Book',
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
      },
    );
  }
}
