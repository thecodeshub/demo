import '../../core/constants/api_constants.dart';
import '../../data/models/customer.dart';
import '../../data/models/customer_page.dart';

/// Cached customer snapshot paired with when it was stored.
class CachedCustomerSnapshot {
  const CachedCustomerSnapshot({
    required this.page,
    this.cachedAt,
  });

  final CustomerPage page;
  final DateTime? cachedAt;
}

/// Abstract repository boundary separating state management from data sources.
abstract class CustomerRepository {
  Future<CustomerPage> getCustomers({
    int limit = ApiConstants.pageSize,
    int skip = 0,
  });

  Future<CustomerPage> searchCustomers({
    required String query,
    int limit = ApiConstants.pageSize,
    int skip = 0,
  });

  Future<Customer> getCustomerById(int id);

  Future<void> cacheCustomers(CustomerPage page);

  Future<CachedCustomerSnapshot?> getCachedCustomers();

  Future<Customer?> getCachedCustomerById(int id);
}

