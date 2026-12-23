import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/api_constants.dart';
import '../../data/datasources/customer_local_data_source.dart';
import '../../data/datasources/customer_remote_data_source.dart';
import '../../data/repositories/customer_repository_impl.dart';
import '../../domain/repositories/customer_repository.dart';

/// Optional override for pre-initialized [SharedPreferences] (e.g., in `main` or tests).
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final searchDebounceDurationProvider = Provider<Duration>(
  (ref) => ApiConstants.searchDebounceDuration,
);

final customerRemoteDataSourceProvider = Provider<CustomerRemoteDataSource>(
  (ref) => CustomerRemoteDataSource(client: ref.watch(httpClientProvider)),
);

final customerLocalDataSourceProvider = Provider<CustomerLocalDataSource>(
  (ref) => CustomerLocalDataSource(
    preferences: ref.watch(sharedPreferencesProvider),
  ),
);

final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => CustomerRepositoryImpl(
    remoteDataSource: ref.watch(customerRemoteDataSourceProvider),
    localDataSource: ref.watch(customerLocalDataSourceProvider),
  ),
);

