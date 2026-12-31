import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class EmailService {
  static const String scriptUrl =
      'https://script.google.com/macros/s/AKfycbzQKghqrQZ1PHgwf7qzXYzboe90lrf9gipWeBGknISCWXWV0nPBwv3-8HtD-N_NDrv7UA/exec';

  static Future<void> sendOrderEmail({
    required String to,
    required String customerName,
    required String orderId,
    required String status,
    required String type,
    num? totalPrice,
  }) async {
    final trimmedUrl = scriptUrl.trim();
    if (trimmedUrl.isEmpty ||
        trimmedUrl.contains('PUT_YOUR_APPS_SCRIPT_URL_HERE')) {
      debugPrint(
        'EmailService skipped: Apps Script URL is not configured yet.',
      );
      return;
    }

    final trimmedTo = to.trim();
    if (trimmedTo.isEmpty) {
      debugPrint('EmailService skipped: recipient email is empty.');
      return;
    }

    try {
      final response = await http
          .post(
            Uri.parse(trimmedUrl),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'to': trimmedTo,
              'customerName': customerName,
              'orderId': orderId,
              'status': status,
              'type': type,
              'totalPrice': ?totalPrice,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint(
          'EmailService warning (${response.statusCode}): ${response.body}',
        );
      }
    } on TimeoutException {
      debugPrint('EmailService warning: request timed out after 10s.');
    } catch (e) {
      debugPrint('EmailService warning: $e');
    }
  }
}
