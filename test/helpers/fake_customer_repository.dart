import 'package:demo/core/constants/api_constants.dart';
import 'package:demo/data/models/customer.dart';
import 'package:demo/data/models/customer_page.dart';
import 'package:demo/domain/repositories/customer_repository.dart';

Customer buildTestCustomer({
  int id = 1,
  String firstName = 'Emily',
  String lastName = 'Johnson',
  String? email,
  String phone = '+1 555-0100',
  String companyName = 'Acme Corp',
  String jobTitle = 'Sales Manager',
  String department = 'Sales',
  String street = '626 Main Street',
  String city = 'Phoenix',
  String stateCode = 'MS',
  String postalCode = '29112',
  String country = 'United States',
}) {
  return Customer(
    id: id,
    firstName: firstName,
    lastName: lastName,
    email: email ?? '${firstName.toLowerCase()}.${lastName.toLowerCase()}@example.com',
    phone: phone,
    // Empty URL avoids network image errors inside widget tests.
    imageUrl: '',
    address: CustomerAddress(
      street: street,
      city: city,
      state: 'Mississippi',
      stateCode: stateCode,
      postalCode: postalCode,
      country: country,
    ),
    company: CustomerCompany(
      name: companyName,
      title: jobTitle,
      department: department,
    ),
    role: 'admin',
    username: firstName.toLowerCase(),
  );
}

class FakeCustomerRepository implements CustomerRepository {
  FakeCustomerRepository({
    this.onGetCustomers,
    this.onSearchCustomers,
    this.onGetCustomerById,
    this.cachedSnapshot,
  });

  Future<CustomerPage> Function(int limit, int skip)? onGetCustomers;
  Future<CustomerPage> Function(String query, int limit, int skip)?
      onSearchCustomers;
  Future<Customer> Function(int id)? onGetCustomerById;

  CachedCustomerSnapshot? cachedSnapshot;
  final List<String> searchCalls = [];
  final List<int> skipCalls = [];
  final List<int> detailCalls = [];
  int cacheWriteCount = 0;

  @override
  Future<CustomerPage> getCustomers({
    int limit = ApiConstants.pageSize,
    int skip = 0,
  }) async {
    skipCalls.add(skip);
    if (onGetCustomers != null) {
      return onGetCustomers!(limit, skip);
    }
    return const CustomerPage(customers: [], total: 0, skip: 0, limit: 20);
  }

  @override
  Future<CustomerPage> searchCustomers({
    required String query,
    int limit = ApiConstants.pageSize,
    int skip = 0,
  }) async {
    searchCalls.add(query);
    if (onSearchCustomers != null) {
      return onSearchCustomers!(query, limit, skip);
    }
    return const CustomerPage(customers: [], total: 0, skip: 0, limit: 20);
  }

  @override
  Future<Customer> getCustomerById(int id) async {
    detailCalls.add(id);
    if (onGetCustomerById != null) {
      return onGetCustomerById!(id);
    }
    return buildTestCustomer(id: id);
  }

  @override
  Future<void> cacheCustomers(CustomerPage page) async {
    cacheWriteCount++;
    cachedSnapshot = CachedCustomerSnapshot(
      page: page,
      cachedAt: DateTime(2026, 12, 23, 12, 30),
    );
  }

  @override
  Future<CachedCustomerSnapshot?> getCachedCustomers() async => cachedSnapshot;

  @override
  Future<Customer?> getCachedCustomerById(int id) async {
    final customers = cachedSnapshot?.page.customers ?? const [];
    for (final customer in customers) {
      if (customer.id == id) return customer;
    }
    return null;
  }
}

