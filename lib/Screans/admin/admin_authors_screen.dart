import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:flutter_application_1/core/helpers/image_picker_error_helper.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class AdminAuthorsScreen extends StatefulWidget {
  const AdminAuthorsScreen({super.key});

  @override
  State<AdminAuthorsScreen> createState() => _AdminAuthorsScreenState();
}

class _AdminAuthorsScreenState extends State<AdminAuthorsScreen> {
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

  bool get _canManageAuthors =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('authors'));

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

  void _openAuthorForm({String? docId, Map<String, dynamic>? initialData}) {
    if (!_canManageAuthors) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AuthorFormSheet(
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
    required String name,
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
            'Delete Author',
            style: TextStyle(
              fontFamily: 'Open Sans',
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: _textColor,
            ),
          ),
          content: Text(
            'Are you sure you want to delete "$name"?',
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
      await FirebaseFirestore.instance.collection('authors').doc(docId).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Author deleted successfully'),
            backgroundColor: _primaryColor,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to delete author: $e'),
            backgroundColor: _dangerColor,
          ),
        );
    }
  }

  Widget _buildAuthorAvatar(String photoUrl) {
    return ClipOval(
      child: Container(
        width: 56,
        height: 56,
        color: _primaryLightColor,
        child: photoUrl.isNotEmpty
            ? Image.network(
                photoUrl,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.person_outline_rounded,
                  color: _primaryColor,
                  size: 28,
                ),
              )
            : const Icon(
                Icons.person_outline_rounded,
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
          'Manage Authors',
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
      floatingActionButton: (!showLoadingAccess && _canManageAuthors)
          ? FloatingActionButton.extended(
              onPressed: () => _openAuthorForm(),
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text(
                'Add Author',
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
            : !_canManageAuthors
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
                            'You do not have permission to manage authors.',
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
                                hintText: 'Search by author name...',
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
                                  .collection('authors')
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
                                        'Could not load authors. Please try again.',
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
                                  if (_searchQuery.isEmpty) return true;
                                  final data =
                                      doc.data() as Map<String, dynamic>? ?? {};
                                  final name = (data['name'] as String? ?? '')
                                      .toLowerCase();
                                  return name.contains(_searchQuery);
                                }).toList();

                                if (filteredDocs.isEmpty) {
                                  return Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.people_outline_rounded,
                                            size: 48,
                                            color: _subtitleColor,
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            _searchQuery.isEmpty
                                                ? 'No authors yet. Tap "Add Author" to create one.'
                                                : 'No matching authors found.',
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
                                    final name =
                                        (data['name'] as String? ?? '').trim();
                                    final bio =
                                        (data['bio'] as String? ?? '').trim();
                                    final photoUrl =
                                        (data['photoUrl'] as String? ?? '')
                                            .trim();

                                    return Container(
                                      padding: const EdgeInsets.all(14),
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
                                            CrossAxisAlignment.center,
                                        children: [
                                          _buildAuthorAvatar(photoUrl),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  name.isNotEmpty
                                                      ? name
                                                      : 'Unnamed Author',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontFamily: 'Open Sans',
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15,
                                                    color: _textColor,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  bio.isNotEmpty
                                                      ? bio
                                                      : 'No bio added yet.',
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontFamily: 'Roboto',
                                                    fontSize: 13,
                                                    color: _subtitleColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Edit author',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              color: _primaryColor,
                                              size: 20,
                                            ),
                                            onPressed: () => _openAuthorForm(
                                              docId: doc.id,
                                              initialData: data,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Delete author',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                              color: _dangerColor,
                                              size: 20,
                                            ),
                                            onPressed: () => _confirmDelete(
                                              docId: doc.id,
                                              name: name.isNotEmpty
                                                  ? name
                                                  : 'Unnamed Author',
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
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }
}

class _AuthorFormSheet extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? initialData;
  final ValueChanged<String> onSaved;

  const _AuthorFormSheet({
    required this.docId,
    required this.initialData,
    required this.onSaved,
  });

  @override
  State<_AuthorFormSheet> createState() => _AuthorFormSheetState();
}

class _AuthorFormSheetState extends State<_AuthorFormSheet> {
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

  late final TextEditingController _nameController;
  late final TextEditingController _bioController;

  Uint8List? _selectedImageBytes;
  String _selectedImageName = 'author.jpg';
  String _existingPhotoUrl = '';
  bool _isSaving = false;
  String? _formError;

  bool get _isEditing => widget.docId != null;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    _nameController =
        TextEditingController(text: (data?['name'] as String? ?? '').trim());
    _bioController =
        TextEditingController(text: (data?['bio'] as String? ?? '').trim());
    _existingPhotoUrl = (data?['photoUrl'] as String? ?? '').trim();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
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

  Future<void> _saveAuthor() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _formError = null;
    });

    try {
      String finalPhotoUrl = _existingPhotoUrl;
      if (_selectedImageBytes != null) {
        finalPhotoUrl = await _uploadToCloudinary(
          _selectedImageBytes!,
          _selectedImageName,
        );
      }

      final payload = <String, dynamic>{
        'name': _nameController.text.trim(),
        'bio': _bioController.text.trim(),
        'photoUrl': finalPhotoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final authorsRef = FirebaseFirestore.instance.collection('authors');
      if (_isEditing) {
        await authorsRef.doc(widget.docId).update(payload);
      } else {
        payload['createdAt'] = FieldValue.serverTimestamp();
        await authorsRef.add(payload);
      }

      if (!mounted) return;
      Navigator.pop(context);
      widget.onSaved(
        _isEditing
            ? 'Author updated successfully'
            : 'Author added successfully',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _formError = '$e'.replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _buildPhotoPreview() {
    if (_selectedImageBytes != null) {
      return Image.memory(
        _selectedImageBytes!,
        width: 72,
        height: 72,
        fit: BoxFit.cover,
      );
    }
    if (_existingPhotoUrl.isNotEmpty) {
      return Image.network(
        _existingPhotoUrl,
        width: 72,
        height: 72,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.person_outline_rounded,
          color: _primaryColor,
          size: 32,
        ),
      );
    }
    return const Icon(
      Icons.person_outline_rounded,
      color: _primaryColor,
      size: 32,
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
                  _isEditing ? 'Edit Author' : 'Add New Author',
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
                    ClipOval(
                      child: Container(
                        width: 72,
                        height: 72,
                        color: _primaryLightColor,
                        child: _buildPhotoPreview(),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Author Photo',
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
                            onPressed: _isSaving ? null : _pickPhoto,
                            icon: const Icon(
                              Icons.upload_rounded,
                              size: 18,
                              color: _primaryColor,
                            ),
                            label: Text(
                              (_selectedImageBytes != null ||
                                      _existingPhotoUrl.isNotEmpty)
                                  ? 'Change Photo'
                                  : 'Choose Photo',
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
                  controller: _nameController,
                  enabled: !_isSaving,
                  decoration: _inputDecoration('Name *', 'Enter author name'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Author name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bioController,
                  enabled: !_isSaving,
                  maxLines: 3,
                  decoration: _inputDecoration(
                    'Bio (Optional)',
                    'Short biography of the author...',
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
                    onPressed: _isSaving ? null : _saveAuthor,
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
                            _isEditing ? 'Save Changes' : 'Add Author',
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
