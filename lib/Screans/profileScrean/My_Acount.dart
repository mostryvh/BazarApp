import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/custom_elevated_button.dart';
import 'package:flutter_application_1/core/helpers/image_picker_error_helper.dart';
import 'package:flutter_application_1/core/helpers/navigation_helper.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:flutter_application_1/core/helpers/text_filde_helper.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class MyAcount extends StatefulWidget {
  const MyAcount({super.key});

  @override
  State<MyAcount> createState() => _MyAcountState();
}

class _MyAcountState extends State<MyAcount> {
  final TextEditingController nameMYAcount = TextEditingController();
  final TextEditingController emailMyAcount = TextEditingController();
  final TextEditingController phoneMyAcount = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  final String _cloudName = 'gibdzo1t';
  final String _uploadPreset = 'bazar_profile';

  Uint8List? _selectedImageBytes;
  String _selectedImageName = 'profile.jpg';
  String _photoUrl = '';
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  @override
  void dispose() {
    nameMYAcount.dispose();
    emailMyAcount.dispose();
    phoneMyAcount.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      final data = doc.data();

      nameMYAcount.text =
          (data?['name'] as String?) ??
          user.displayName ??
          SharedPrefsHelper.getData(key: 'userName') ??
          '';
      emailMyAcount.text = (data?['email'] as String?) ?? user.email ?? '';
      phoneMyAcount.text = (data?['phone'] as String?) ?? '';
      _photoUrl = (data?['photoUrl'] as String?) ?? '';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 800,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        if (!mounted) return;
        setState(() {
          _selectedImageBytes = bytes;
          _selectedImageName = picked.name;
        });
      }
    } catch (e) {
      debugPrint('Image picker error: $e');
      if (!mounted) return;
      final message = ImagePickerErrorHelper.message(
        e,
        fallback: 'تعذر اختيار صورة الملف الشخصي',
      );
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<String?> _uploadToCloudinary(Uint8List bytes, String fileName) async {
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
      return decoded['secure_url'] as String?;
    } else {
      debugPrint('Cloudinary error (${response.statusCode}): $body');
      throw Exception('فشل رفع الصورة (${response.statusCode}): $body');
    }
  }

  Future<void> _saveChanges() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final newName = nameMYAcount.text.trim();
    final newPhone = phoneMyAcount.text.trim();

    if (newName.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Name cannot be empty.")));
      return;
    }

    if (newPhone.isNotEmpty && !RegExp(r'^01[0-9]{9}$').hasMatch(newPhone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter a valid 11-digit Egyptian phone number."),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      String finalPhotoUrl = _photoUrl;

      if (_selectedImageBytes != null) {
        final uploadedUrl = await _uploadToCloudinary(
          _selectedImageBytes!,
          _selectedImageName,
        );
        if (uploadedUrl != null) {
          finalPhotoUrl = uploadedUrl;
        }
      }

      await _firestore.collection('users').doc(user.uid).update({
        'name': newName,
        'phone': newPhone,
        'photoUrl': finalPhotoUrl,
      });

      await user.updateDisplayName(newName);

      SharedPrefsHelper.saveData(key: 'userName', value: newName);
      SharedPrefsHelper.saveData(key: 'userEmail', value: emailMyAcount.text);
      SharedPrefsHelper.saveData(key: 'userPhotoUrl', value: finalPhotoUrl);

      if (!mounted) return;
      FocusScope.of(context).unfocus();
      Future.delayed(const Duration(milliseconds: 150), () {
        if (!mounted) return;
        NavigationHelper.goBack(context);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Failed to save changes: $e")));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  ImageProvider _getAvatarProvider() {
    if (_selectedImageBytes != null) {
      return MemoryImage(_selectedImageBytes!);
    }
    if (_photoUrl.isNotEmpty) {
      return NetworkImage(_photoUrl);
    }
    return const AssetImage('assets/images/profileImage.png');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFFFFF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF121212)),
          onPressed: () {
            FocusScope.of(context).unfocus();
            Future.delayed(const Duration(milliseconds: 150), () {
              if (!context.mounted) return;
              NavigationHelper.goBack(context);
            });
          },
        ),
        title: const Text(
          "My Account",
          style: TextStyle(
            fontFamily: 'OpenSans',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            height: 1.40,
            color: Color(0xFF121212),
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 52,
                            backgroundColor: const Color(0xFFF3F0FA),
                            backgroundImage: _getAvatarProvider(),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: InkWell(
                              onTap: _pickImage,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF54408C),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Textfildehelper(
                      labelText: "Name",
                      hintText: "Your name",
                      controller: nameMYAcount,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "Email",
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        color: Color(0xFF121212),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: emailMyAcount,
                      readOnly: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF2F2F2),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Textfildehelper(
                      labelText: "Phone Number",
                      hintText: "01xxxxxxxxx",
                      controller: phoneMyAcount,
                    ),
                    const SizedBox(height: 24),
                    _isSaving
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButtonHelper(
                            onPressed: _saveChanges,
                            textBottom: "Save Changes",
                          ),
                  ],
                ),
              ),
            ),
    );
  }
}
