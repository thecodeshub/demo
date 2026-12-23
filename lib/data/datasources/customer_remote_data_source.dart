import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../models/customer.dart';
import '../models/customer_page.dart';

/// Handles all HTTP communication with the DummyJSON Users API.
///
/// Deliberately avoids `dart:io` so the app builds cleanly across mobile,
/// desktop, and web (`IOClient` wraps socket errors as [http.ClientException]).
class CustomerRemoteDataSource {
  CustomerRemoteDataSource({
    http.Client? client,
    this.baseUrl = ApiConstants.baseUrl,
    this.timeout = ApiConstants.requestTimeout,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  Future<CustomerPage> fetchCustomers({
    int limit = ApiConstants.pageSize,
    int skip = 0,
  }) async {
    final uri = Uri.parse(baseUrl).replace(
      path: ApiConstants.usersPath,
      queryParameters: {
        'limit': '$limit',
        'skip': '$skip',
      },
    );
    final json = await _getJson(uri);
    return CustomerPage.fromJson(json);
  }

  Future<CustomerPage> searchCustomers({
    required String query,
    int limit = ApiConstants.pageSize,
    int skip = 0,
  }) async {
    final uri = Uri.parse(baseUrl).replace(
      path: ApiConstants.searchUsersPath,
      queryParameters: {
        'q': query.trim(),
        'limit': '$limit',
        'skip': '$skip',
      },
    );
    final json = await _getJson(uri);
    return CustomerPage.fromJson(json);
  }

  Future<Customer> fetchCustomerById(int id) async {
    final uri = Uri.parse(baseUrl).replace(
      path: '${ApiConstants.usersPath}/$id',
    );
    final json = await _getJson(uri);
    return Customer.fromJson(json);
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final response = await _client.get(uri).timeout(timeout);

      if (response.statusCode == 404) {
        throw const AppException(
          type: AppErrorType.notFound,
          message: 'Customer record was not found.',
          statusCode: 404,
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AppException(
          type: AppErrorType.server,
          message: 'Server returned an unexpected error (${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const AppException(
          type: AppErrorType.parsing,
          message: 'Unexpected response format from the server.',
        );
      }
      return decoded;
    } on AppException {
      rethrow;
    } on TimeoutException {
      throw const AppException(
        type: AppErrorType.timeout,
        message: 'The request timed out. Please check your connection and try again.',
      );
    } on http.ClientException {
      throw const AppException(
        type: AppErrorType.noInternet,
        message: 'No internet connection. Please check your network and retry.',
      );
    } on FormatException {
      throw const AppException(
        type: AppErrorType.parsing,
        message: 'Could not read data returned by the server.',
      );
    } catch (_) {
      throw const AppException(
        type: AppErrorType.unknown,
        message: 'Something went wrong. Please try again.',
      );
    }
  }
}

