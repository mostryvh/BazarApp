import 'dart:async';
import 'dart:convert';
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

  test('posts JSON with the plain-text content type for Apps Script', () async {
    final client = _RecordingHttpClient();

    final error = await HttpOverrides.runZoned(
      () => EmailService.sendSupportMessage(
        customerEmail: 'reader@example.com',
        message: 'I need help with an order.',
      ),
      createHttpClient: (_) => client,
    );

    expect(error, isNull);
    expect(
      client.request.headers.recordedContentType,
      'text/plain;charset=utf-8',
    );
    expect(
      jsonDecode(utf8.decode(client.request.body)),
      containsPair('type', 'support_message'),
    );
  });

  test('order email requests also use the plain-text content type', () async {
    final client = _RecordingHttpClient();

    await HttpOverrides.runZoned(
      () => EmailService.sendOrderEmail(
        to: 'reader@example.com',
        customerName: 'Test Customer',
        orderId: 'test-order',
        status: 'pending',
        type: 'created',
      ),
      createHttpClient: (_) => client,
    );

    expect(
      client.request.headers.recordedContentType,
      'text/plain;charset=utf-8',
    );
    expect(
      jsonDecode(utf8.decode(client.request.body)),
      containsPair('orderId', 'test-order'),
    );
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

class _RecordingHttpClient implements HttpClient {
  late final _RecordingHttpClientRequest request;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    request = _RecordingHttpClientRequest();
    return request;
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingHttpClientRequest implements HttpClientRequest {
  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  final body = <int>[];
  @override
  late final _RecordingHttpHeaders headers = _RecordingHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _RecordingHttpClientResponse();

  @override
  void add(List<int> data) => body.addAll(data);

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      body.addAll(chunk);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingHttpHeaders implements HttpHeaders {
  String? recordedContentType;

  @override
  List<String>? operator [](String name) => null;

  @override
  void forEach(void Function(String name, List<String> values) action) {}

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    if (name.toLowerCase() == HttpHeaders.contentTypeHeader) {
      recordedContentType = value.toString();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final _responseBytes = utf8.encode('{"ok":true}');

  @override
  HttpHeaders get headers => _RecordingHttpHeaders();

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => _responseBytes.length;

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => true;

  @override
  String get reasonPhrase => 'OK';

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_responseBytes).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
