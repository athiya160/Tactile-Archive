import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:libri_flow/core/data/mock_catalog_datasource.dart';
import 'package:libri_flow/core/error/failures.dart';
import 'package:libri_flow/core/network/api_client.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const secretToken = 'jwt_secret_token_never_log_me_987654';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.token = secretToken;
    ApiService.refreshToken = null;
  });

  tearDown(() {
    ApiService.token = null;
    ApiService.refreshToken = null;
    debugPrint = debugPrintSynchronously;
  });

  group('Phase 1A: ApiClient Real Request Dispatch & Token Redaction', () {
    test('POST /payments/create-order hits real HTTP client instead of mock interception', () async {
      final calls = <http.Request>[];
      final mockHttp = MockClient((request) async {
        calls.add(request);
        if (request.url.path == '/payments/create-order') {
          return http.Response(
            jsonEncode({
              'is_cod': false,
              'razorpay_order_id': 'order_real_server_101',
              'amount': 49900,
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final client = ApiClient(httpClient: mockHttp, baseUrl: 'https://api.example.com');
      final res = await client.postJson(
        '/payments/create-order',
        body: {'payment_method': 'card', 'shipping_address': 'Bengaluru', 'mode': 'purchase'},
      );

      expect(calls, hasLength(1));
      expect(calls.first.method, equals('POST'));
      expect(calls.first.url.path, equals('/payments/create-order'));
      expect(res['razorpay_order_id'], equals('order_real_server_101'));
      expect(res['is_mock'], isNull);
    });

    test('POST /payments/verify hits real HTTP client and propagates server errors', () async {
      final calls = <http.Request>[];
      final mockHttp = MockClient((request) async {
        calls.add(request);
        return http.Response(jsonEncode({'detail': 'Invalid signature'}), 400);
      });

      final client = ApiClient(httpClient: mockHttp, baseUrl: 'https://api.example.com');
      await expectLater(
        () => client.postJson(
          '/payments/verify',
          body: {'razorpay_order_id': 'o1', 'razorpay_payment_id': 'p1', 'razorpay_signature': 'bad'},
        ),
        throwsA(isA<ServerFailure>()),
      );

      expect(calls, hasLength(1));
      expect(calls.first.url.path, equals('/payments/verify'));
    });

    test('POST /books hits real HTTP client and does not mutate MockCatalogDataSource', () async {
      final initialCount = MockCatalogDataSource.books.length;
      final calls = <http.Request>[];
      final mockHttp = MockClient((request) async {
        calls.add(request);
        return http.Response(jsonEncode({'id': 42, 'approval_status': 'pending_approval'}), 201);
      });

      final client = ApiClient(httpClient: mockHttp, baseUrl: 'https://api.example.com');
      final res = await client.postJson(
        '/books',
        body: {'title': 'Real Listing', 'author': 'Author', 'price': 250.0},
      );

      expect(calls, hasLength(1));
      expect(calls.first.url.path, equals('/books'));
      expect(res['id'], equals(42));
      expect(MockCatalogDataSource.books.length, equals(initialCount));
    });

    test('ApiClient and ApiService never print Bearer or raw Authorization tokens', () async {
      final logs = <String>[];
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };

      final mockHttp = MockClient((request) async {
        expect(request.headers['Authorization'], equals('Bearer $secretToken'));
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final client = ApiClient(httpClient: mockHttp, baseUrl: 'https://api.example.com');
      await client.getJson('/orders');
      await client.postJson('/orders/borrow', body: {'book_id': 1, 'duration_days': 7});
      await client.putJson('/settings', body: {'notifications': true});
      await client.deleteJson('/favorites/1');

      // Exercise ApiService HTTP header construction path as well
      try {
        await ApiService.get('/books').timeout(const Duration(milliseconds: 50));
      } catch (_) {}

      final joinedLogs = logs.join('\n');
      expect(joinedLogs.contains(secretToken), isFalse);
      expect(joinedLogs.contains('Bearer '), isFalse);
      expect(joinedLogs.contains('Authorization'), isFalse);
    });
  });
}
