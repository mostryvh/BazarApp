import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:flutter_application_1/cubit/Authentication_cubit/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(AuthState());

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isGoogleInitialized = false;

  void togglePass() {
    emit(state.copyWith(showPass: !state.showPass));
  }

  void validateName(String name) {
    final nameRegex = RegExp(r'^[a-zA-Z\u0600-\u06FF\s]+$');
    if (name.trim().isEmpty) {
      emit(state.copyWith(nameErr: "Name is required"));
    } else if (!nameRegex.hasMatch(name.trim())) {
      emit(state.copyWith(nameErr: "Name must contain only letters"));
    } else {
      emit(state.copyWith(nameErr: ""));
    }
  }

  void validateEmail(String email) {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      emit(state.copyWith(emailErr: 'Email is required'));
    } else if (!trimmed.contains('@') || !trimmed.contains('.')) {
      emit(state.copyWith(emailErr: 'The email format is incorrect.'));
    } else {
      emit(state.copyWith(emailErr: ''));
    }
  }

  void validatePassword(String password) {
    if (password.isEmpty) {
      emit(state.copyWith(passErr: 'Password is required'));
    } else if (password.length < 8) {
      emit(state.copyWith(passErr: 'Password must be at least 8 characters'));
    } else {
      emit(state.copyWith(passErr: ''));
    }
  }

  bool validateAll({
    required String name,
    required String email,
    required String password,
  }) {
    validateName(name);
    validateEmail(email);
    validatePassword(password);

    return state.nameErr.isEmpty &&
        state.emailErr.isEmpty &&
        state.passErr.isEmpty;
  }

  Future<bool> registerWithFirebase({
    required String name,
    required String email,
    required String password,
  }) async {
    final isValid = validateAll(name: name, email: email, password: password);
    if (!isValid) return false;

    emit(state.copyWith(isLoading: true, authErr: ''));

    try {
      final cleanName = name.trim();
      final cleanEmail = email.trim();

      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(cleanName);

        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': cleanName,
          'email': cleanEmail,
          'phone': '',
          'role': 'user',
          'photoUrl': '',
          'favorites': [],
          'createdAt': FieldValue.serverTimestamp(),
        });

        await user.sendEmailVerification();

        SharedPrefsHelper.saveData(key: 'userName', value: cleanName);
        SharedPrefsHelper.saveData(key: 'userEmail', value: cleanEmail);
        SharedPrefsHelper.saveData(key: 'userRole', value: 'user');
      }

      emit(state.copyWith(isLoading: false, userRole: 'user'));
      return true;
    } on FirebaseAuthException catch (e) {
      emit(state.copyWith(
        isLoading: false,
        authErr: _mapFirebaseError(e.code),
      ));
      return false;
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        authErr: 'Something went wrong: $e',
      ));
      return false;
    }
  }

  Future<String?> loginWithFirebase({
    required String email,
    required String password,
  }) async {
    validateEmail(email);
    if (password.isEmpty) {
      emit(state.copyWith(passErr: 'Password is required'));
    } else {
      emit(state.copyWith(passErr: ''));
    }

    if (state.emailErr.isNotEmpty || state.passErr.isNotEmpty) {
      return null;
    }

    emit(state.copyWith(isLoading: true, authErr: ''));

    try {
      final cleanEmail = email.trim();
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        emit(state.copyWith(isLoading: false, authErr: 'Login failed.'));
        return null;
      }

      final doc = await _firestore.collection('users').doc(user.uid).get();
      final data = doc.data();
      final role = (data?['role'] as String?) ?? 'user';
      final name = (data?['name'] as String?) ?? (user.displayName ?? '');

      SharedPrefsHelper.saveData(key: 'userName', value: name);
      SharedPrefsHelper.saveData(key: 'userEmail', value: cleanEmail);
      SharedPrefsHelper.saveData(key: 'userRole', value: role);

      emit(state.copyWith(
        isLoading: false,
        userRole: role,
        isEmailVerified: user.emailVerified,
      ));
      return role;
    } on FirebaseAuthException catch (e) {
      emit(state.copyWith(
        isLoading: false,
        authErr: _mapFirebaseError(e.code),
      ));
      return null;
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        authErr: 'Something went wrong: $e',
      ));
      return null;
    }
  }

  Future<String?> signInWithGoogle() async {
    emit(state.copyWith(isLoading: true, authErr: ''));

    try {
      UserCredential credential;

      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        credential = await _auth.signInWithPopup(provider);
      } else if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        if (!_isGoogleInitialized) {
          await GoogleSignIn.instance.initialize();
          _isGoogleInitialized = true;
        }
        final GoogleSignInAccount googleUser =
            await GoogleSignIn.instance.authenticate();
        final GoogleSignInAuthentication googleAuth = googleUser.authentication;

        final oauthCredential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        );
        credential = await _auth.signInWithCredential(oauthCredential);
      } else {
        emit(state.copyWith(
          isLoading: false,
          authErr: 'Google Sign-In is supported on Android and Web only.',
        ));
        return null;
      }

      final user = credential.user;
      if (user == null) {
        emit(state.copyWith(isLoading: false, authErr: 'Google login failed.'));
        return null;
      }

      final userRef = _firestore.collection('users').doc(user.uid);
      final doc = await userRef.get();

      String role = 'user';
      String name = user.displayName ?? '';
      String photoUrl = user.photoURL ?? '';

      if (!doc.exists) {
        await userRef.set({
          'uid': user.uid,
          'name': name,
          'email': user.email ?? '',
          'phone': '',
          'role': 'user',
          'photoUrl': photoUrl,
          'favorites': [],
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        final data = doc.data();
        role = (data?['role'] as String?) ?? 'user';
        name = (data?['name'] as String?) ?? name;
        photoUrl = (data?['photoUrl'] as String?) ?? photoUrl;
      }

      SharedPrefsHelper.saveData(key: 'userName', value: name);
      SharedPrefsHelper.saveData(key: 'userEmail', value: user.email ?? '');
      SharedPrefsHelper.saveData(key: 'userPhotoUrl', value: photoUrl);
      SharedPrefsHelper.saveData(key: 'userRole', value: role);

      emit(state.copyWith(
        isLoading: false,
        userRole: role,
        isEmailVerified: true,
      ));
      return role;
    } on FirebaseAuthException catch (e) {
      debugPrint('Google FirebaseAuthException: ${e.code} - ${e.message}');
      emit(state.copyWith(
        isLoading: false,
        authErr: _mapFirebaseError(e.code),
      ));
      return null;
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      emit(state.copyWith(
        isLoading: false,
        authErr: 'Google Sign-In failed: $e',
      ));
      return null;
    }
  }

  Future<bool> checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final updatedUser = _auth.currentUser;
    final verified = updatedUser?.emailVerified ?? false;
    emit(state.copyWith(isEmailVerified: verified));
    return verified;
  }

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  Future<bool> resetPassword(String email) async {
    validateEmail(email);
    if (state.emailErr.isNotEmpty) return false;

    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return true;
    } on FirebaseAuthException catch (e) {
      emit(state.copyWith(authErr: _mapFirebaseError(e.code)));
      return false;
    }
  }

  String _mapFirebaseError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'weak-password':
        return 'Password is too weak.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'popup-closed-by-user':
        return 'Google sign-in popup was closed.';
      case 'popup-blocked':
        return 'Popup was blocked by browser. Please allow popups.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return 'Authentication error ($code).';
    }
  }
}