import '../../core/constants/api_constants.dart';
import '../../domain/repositories/customer_repository.dart';
import '../datasources/customer_local_data_source.dart';
import '../datasources/customer_remote_data_source.dart';
import '../models/customer.dart';
import '../models/customer_page.dart';

/// Coordinates DummyJSON remote calls with [CustomerLocalDataSource] caching.
class CustomerRepositoryImpl implements CustomerRepository {
  CustomerRepositoryImpl({
    required this._remoteDataSource,
    required this._localDataSource,
  });

  final CustomerRemoteDataSource _remoteDataSource;
  final CustomerLocalDataSource _localDataSource;

  @override
  Future<CustomerPage> getCustomers({
    int limit = ApiConstants.pageSize,
    int skip = 0,
  }) async {
    final page = await _remoteDataSource.fetchCustomers(
      limit: limit,
      skip: skip,
    );
    // Persist the first page immediately so offline launches always have fresh data.
    if (skip == 0 && page.customers.isNotEmpty) {
      await _localDataSource.cacheCustomerPage(page);
    }
    return page;
  }

  @override
  Future<CustomerPage> searchCustomers({
    required String query,
    int limit = ApiConstants.pageSize,
    int skip = 0,
  }) {
    return _remoteDataSource.searchCustomers(
      query: query,
      limit: limit,
      skip: skip,
    );
  }

  @override
  Future<Customer> getCustomerById(int id) {
    return _remoteDataSource.fetchCustomerById(id);
  }

  @override
  Future<void> cacheCustomers(CustomerPage page) {
    return _localDataSource.cacheCustomerPage(page);
  }

  @override
  Future<CachedCustomerSnapshot?> getCachedCustomers() async {
    final page = await _localDataSource.getCachedCustomerPage();
    if (page == null || page.customers.isEmpty) {
      return null;
    }
    final cachedAt = await _localDataSource.getLastCachedAt();
    return CachedCustomerSnapshot(page: page, cachedAt: cachedAt);
  }

  @override
  Future<Customer?> getCachedCustomerById(int id) {
    return _localDataSource.getCachedCustomerById(id);
  }
}
