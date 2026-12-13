import 'package:dart_secure/dart_secure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Runs [ClientValidator.validateClient] with [handler] standing in for the
/// network, and records the request that was made.
Future<bool> _validate(
  String clientId,
  Future<http.Response> Function(http.Request) handler, {
  List<http.Request>? requests,
}) {
  return http.runWithClient(
    () => ClientValidator.validateClient(clientId),
    () => MockClient((request) {
      requests?.add(request);
      return handler(request);
    }),
  );
}

void main() {
  setUp(() {
    ClientValidator.setBackendBaseUrl('https://example.test/validate/');
  });

  group('ClientValidator.validateClient', () {
    test(
      'POSTs to the configured base URL with the client id appended',
      () async {
        final requests = <http.Request>[];
        await _validate(
          'client-42',
          (_) async => http.Response('{"isAppValid": true}', 200),
          requests: requests,
        );

        expect(requests, hasLength(1));
        expect(requests.single.method, 'POST');
        expect(
          requests.single.url.toString(),
          'https://example.test/validate/client-42',
        );
      },
    );

    test('returns true when the server says the app is valid', () async {
      final result = await _validate(
        'c',
        (_) async => http.Response('{"isAppValid": true}', 200),
      );
      expect(result, isTrue);
    });

    test('returns false when the server says the app is not valid', () async {
      final result = await _validate(
        'c',
        (_) async => http.Response('{"isAppValid": false}', 200),
      );
      expect(result, isFalse);
    });

    test('accepts the legacy "isAppVaild" key', () async {
      final result = await _validate(
        'c',
        (_) async => http.Response('{"isAppVaild": false}', 200),
      );
      expect(result, isFalse);
    });

    test(
      'fails open (returns true) when the validity key is missing',
      () async {
        final result = await _validate(
          'c',
          (_) async => http.Response('{}', 200),
        );
        expect(result, isTrue);
      },
    );

    test('fails open (returns true) on a non-200 response', () async {
      final result = await _validate(
        'c',
        (_) async => http.Response('down', 503),
      );
      expect(result, isTrue);
    });

    test('fails open (returns true) on a network error', () async {
      final result = await _validate(
        'c',
        (_) async => throw http.ClientException('no network'),
      );
      expect(result, isTrue);
    });
  });
}
