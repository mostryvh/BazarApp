import 'package:flutter/services.dart';

class ImagePickerErrorHelper {
  static String message(Object error, {required String fallback}) {
    if (error is PlatformException) {
      final code = error.code.toLowerCase();
      if (code.contains('camera') && code.contains('denied')) {
        return 'Camera access was denied. BazarApp needs it to take this picture. '
            'Allow camera access in Settings and try again.';
      }
      if (code.contains('permission') ||
          code.contains('denied') ||
          code.contains('photo_access')) {
        return 'Photo access was denied. BazarApp needs it to attach this image. '
            'Allow photo access in Settings and try again.';
      }
    }

    return '$fallback: ${error.toString().replaceFirst('Exception: ', '')}';
  }
}
