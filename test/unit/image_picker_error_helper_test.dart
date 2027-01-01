import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/helpers/image_picker_error_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('explains photo-library permission denial', () {
    final message = ImagePickerErrorHelper.message(
      PlatformException(code: 'photo_access_denied'),
      fallback: 'Failed to pick image',
    );

    expect(message, contains('access was denied'));
    expect(message, contains('Settings'));
  });

  test('preserves a useful message for other picker errors', () {
    final message = ImagePickerErrorHelper.message(
      Exception('picker unavailable'),
      fallback: 'Failed to pick image',
    );

    expect(message, 'Failed to pick image: picker unavailable');
  });
}
