import 'dart:async';
import 'dart:io';

import 'package:flutter_application_1/core/helpers/email_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses a configured Apps Script URL without a placeholder', () {
    expect(EmailService.scriptUrl.trim(), isNotEmpty);
    expect(
      EmailService.scriptUrl,
      isNot(contains('PUT_YOUR_APPS_SCRIPT_URL_HERE')),
    );
  });

  test('skips sending when the recipient email is empty', () async {
    await expectLater(
      EmailService.sendOrderEmail(
        to: '  ',
        customerName: 'Test Customer',
        orderId: 'test-order',
        status: 'pending',
        type: 'created',
      ),
      completes,
    );
  });

  test(
    'returns a clear error when a support message cannot reach the network',
    () async {
      final error = await HttpOverrides.runZoned(
        () => EmailService.sendSupportMessage(
          customerEmail: 'reader@example.com',
          message: 'I need help with an order.',
        ),
        createHttpClient: (_) => _FailingHttpClient(),
      );

      expect(error, contains('connection'));
    },
  );

  test('validates support message fields before sending', () async {
    final error = await EmailService.sendSupportMessage(
      customerEmail: ' ',
      message: ' ',
    );

    expect(error, 'Enter your email address and message.');
  });

  test('handles a network failure without throwing', () async {
    await HttpOverrides.runZoned(
      () => expectLater(
        EmailService.sendOrderEmail(
          to: 'reader@example.com',
          customerName: 'Test Customer',
          orderId: 'test-order',
          status: 'pending',
          type: 'created',
        ),
        completes,
      ),
      createHttpClient: (_) => _FailingHttpClient(),
    );
  });

  test('handles a request timeout without throwing', () async {
    final supportError = await HttpOverrides.runZoned(() async {
      final orderEmail = EmailService.sendOrderEmail(
        to: 'reader@example.com',
        customerName: 'Test Customer',
        orderId: 'test-order',
        status: 'pending',
        type: 'created',
      );
      final error = await EmailService.sendSupportMessage(
        customerEmail: 'reader@example.com',
        message: 'I need help with an order.',
      );
      await orderEmail;
      return error;
    }, createHttpClient: (_) => _HangingHttpClient());

    expect(supportError, contains('timed out'));
  });
}

class _FailingHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    throw const SocketException('Simulated test network failure');
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _HangingHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _HangingHttpClientRequest();
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _HangingHttpClientRequest implements HttpClientRequest {
  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  @override
  HttpHeaders get headers => _NoopHttpHeaders();

  @override
  Future<HttpClientResponse> close() {
    return Completer<HttpClientResponse>().future;
  }

  @override
  void add(List<int> data) {}

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
