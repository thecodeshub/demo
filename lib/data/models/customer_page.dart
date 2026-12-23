import 'customer.dart';

/// Paginated response envelope returned by DummyJSON `/users` endpoints.
class CustomerPage {
  const CustomerPage({
    required this.customers,
    required this.total,
    required this.skip,
    required this.limit,
  });

  final List<Customer> customers;
  final int total;
  final int skip;
  final int limit;

  factory CustomerPage.fromJson(Map<String, dynamic> json) {
    final rawUsers = json['users'] as List<dynamic>? ?? const [];
    return CustomerPage(
      customers: rawUsers
          .whereType<Map<String, dynamic>>()
          .map(Customer.fromJson)
          .toList(growable: false),
      total: (json['total'] as num?)?.toInt() ?? 0,
      skip: (json['skip'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'users': customers.map((c) => c.toJson()).toList(growable: false),
        'total': total,
        'skip': skip,
        'limit': limit,
      };
}

