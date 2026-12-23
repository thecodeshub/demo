import 'dart:async';
import 'dart:convert';

import 'package:demo/core/errors/app_exception.dart';
import 'package:demo/data/datasources/customer_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('CustomerRemoteDataSource', () {
    test('fetchCustomers requests limit and skip query parameters', () async {
      late Uri requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'users': [
              {
                'id': 1,
                'firstName': 'Emily',
                'lastName': 'Johnson',
                'email': 'emily@example.com',
              },
            ],
            'total': 208,
            'skip': 20,
            'limit': 20,
          }),
          200,
        );
      });

      final dataSource = CustomerRemoteDataSource(client: client);
      final page = await dataSource.fetchCustomers(limit: 20, skip: 20);

      expect(requestedUri.path, '/users');
      expect(requestedUri.queryParameters['limit'], '20');
      expect(requestedUri.queryParameters['skip'], '20');
      expect(page.customers.single.fullName, 'Emily Johnson');
      expect(page.total, 208);
    });

    test('searchCustomers encodes trimmed query parameter', () async {
      late Uri requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({'users': [], 'total': 0, 'skip': 0, 'limit': 20}),
          200,
        );
      });

      final dataSource = CustomerRemoteDataSource(client: client);
      await dataSource.searchCustomers(query: '  john  ');

      expect(requestedUri.path, '/users/search');
      expect(requestedUri.queryParameters['q'], 'john');
    });

    test('fetchCustomerById hits /users/{id}', () async {
      late Uri requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({'id': 42, 'firstName': 'Grace', 'lastName': 'Hopper'}),
          200,
        );
      });

      final dataSource = CustomerRemoteDataSource(client: client);
      final customer = await dataSource.fetchCustomerById(42);

      expect(requestedUri.path, '/users/42');
      expect(customer.fullName, 'Grace Hopper');
    });

    test('maps ClientException to AppErrorType.noInternet', () async {
      final client = MockClient((_) async {
        throw http.ClientException('Failed host lookup');
      });

      final dataSource = CustomerRemoteDataSource(client: client);

      await expectLater(
        dataSource.fetchCustomers(),
        throwsA(
          isA<AppException>()
              .having((e) => e.type, 'type', AppErrorType.noInternet)
              .having((e) => e.isNetworkIssue, 'isNetworkIssue', isTrue),
        ),
      );
    });

    test('maps TimeoutException to AppErrorType.timeout', () async {
      final client = MockClient((_) async {
        throw TimeoutException('Timed out');
      });

      final dataSource = CustomerRemoteDataSource(client: client);

      await expectLater(
        dataSource.fetchCustomers(),
        throwsA(
          isA<AppException>()
              .having((e) => e.type, 'type', AppErrorType.timeout),
        ),
      );
    });

    test('maps HTTP 500 to AppErrorType.server', () async {
      final client = MockClient((_) async => http.Response('Error', 500));
      final dataSource = CustomerRemoteDataSource(client: client);

      await expectLater(
        dataSource.fetchCustomers(),
        throwsA(
          isA<AppException>()
              .having((e) => e.type, 'type', AppErrorType.server)
              .having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
    });
  });
}

