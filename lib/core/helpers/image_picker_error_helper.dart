import 'package:flutter/services.dart';

class ImagePickerErrorHelper {
  static String message(Object error, {required String fallback}) {
    if (error is PlatformException) {
      final code = error.code.toLowerCase();
      if (code.contains('permission') || code.contains('denied')) {
        return 'Photo library access was denied. Allow access in Settings and try again.';
      }
    }

    return '$fallback: ${error.toString().replaceFirst('Exception: ', '')}';
  }
}
