import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../data/models/customer.dart';
import 'customer_providers.dart';

/// Detail payload paired with a flag indicating whether offline cache was used.
class CustomerDetailResult {
  const CustomerDetailResult({
    required this.customer,
    this.isFromCache = false,
  });

  final Customer customer;
  final bool isFromCache;
}

/// Fetches full customer details from `GET /users/{id}`, gracefully falling
/// back to the cached record when the user is offline.
final customerDetailProvider = FutureProvider.autoDispose
    .family<CustomerDetailResult, int>((ref, customerId) async {
  final repository = ref.watch(customerRepositoryProvider);

  try {
    final customer = await repository.getCustomerById(customerId);
    return CustomerDetailResult(customer: customer);
  } on AppException catch (e) {
    if (e.isNetworkIssue) {
      final cached = await repository.getCachedCustomerById(customerId);
      if (cached != null) {
        return CustomerDetailResult(customer: cached, isFromCache: true);
      }
    }
    rethrow;
  }
});

