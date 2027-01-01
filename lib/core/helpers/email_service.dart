import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class EmailService {
  static const String scriptUrl =
      'https://script.google.com/macros/s/AKfycbzQKghqrQZ1PHgwf7qzXYzboe90lrf9gipWeBGknISCWXWV0nPBwv3-8HtD-N_NDrv7UA/exec';
  static const String supportEmail = 'bazarapp.orders@gmail.com';

  static Map<String, Object?>? _optionalField(String key, Object? value) {
    if (value == null) return null;
    return {key: value};
  }

  static Future<void> sendOrderEmail({
    required String to,
    required String customerName,
    required String orderId,
    required String status,
    required String type,
    num? totalPrice,
    String? paymentMethod,
    String? paymentStatus,
    String? paymentProofUrl,
    num? shippingFee,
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
            headers: const {'Content-Type': 'text/plain;charset=utf-8'},
            body: jsonEncode({
              'to': trimmedTo,
              'customerName': customerName,
              'orderId': orderId,
              'status': status,
              'type': type,
              'totalPrice': ?totalPrice,
              ...?_optionalField('paymentMethod', paymentMethod),
              ...?_optionalField('paymentStatus', paymentStatus),
              ...?_optionalField('paymentProofUrl', paymentProofUrl),
              ...?_optionalField('shippingFee', shippingFee),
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

  static Future<String?> sendSupportMessage({
    required String customerEmail,
    required String message,
  }) async {
    final trimmedUrl = scriptUrl.trim();
    if (trimmedUrl.isEmpty ||
        trimmedUrl.contains('PUT_YOUR_APPS_SCRIPT_URL_HERE')) {
      return 'Support messaging is not configured. Please try again later.';
    }

    final trimmedCustomerEmail = customerEmail.trim();
    final trimmedMessage = message.trim();
    if (supportEmail.trim().isEmpty) {
      return 'The support email address is not configured.';
    }
    if (trimmedCustomerEmail.isEmpty || trimmedMessage.isEmpty) {
      return 'Enter your email address and message.';
    }

    try {
      final response = await http
          .post(
            Uri.parse(trimmedUrl),
            headers: const {'Content-Type': 'text/plain;charset=utf-8'},
            body: jsonEncode({
              'to': supportEmail,
              'customerEmail': trimmedCustomerEmail,
              'customerName': trimmedCustomerEmail,
              'message': trimmedMessage,
              'type': 'support_message',
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint(
          'EmailService support warning (${response.statusCode}): ${response.body}',
        );
        return 'We could not send your message. Please try again.';
      }

      final responseBody = response.body.trim();
      if (responseBody.startsWith('{')) {
        final decoded = jsonDecode(responseBody);
        if (decoded is Map<String, dynamic> &&
            (decoded['ok'] == false ||
                decoded['success'] == false ||
                decoded['status'] == 'error')) {
          return 'We could not send your message. Please try again.';
        }
      }
      return null;
    } on TimeoutException {
      debugPrint('EmailService support warning: request timed out after 10s.');
      return 'Sending timed out. Check your connection and try again.';
    } catch (error) {
      debugPrint('EmailService support warning: $error');
      return 'We could not send your message. Check your connection and try again.';
    }
  }
}
