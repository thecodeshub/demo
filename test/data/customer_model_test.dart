import 'package:demo/data/models/customer.dart';
import 'package:demo/data/models/customer_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Customer model', () {
    test('parses DummyJSON payload and round-trips through toJson', () {
      final json = <String, dynamic>{
        'id': 1,
        'firstName': 'Emily',
        'lastName': 'Johnson',
        'email': 'emily.johnson@x.dummyjson.com',
        'phone': '+81 965-431-3024',
        'username': 'emilys',
        'image': 'https://dummyjson.com/icon/emilys/128',
        'role': 'admin',
        'address': {
          'address': '626 Main Street',
          'city': 'Phoenix',
          'state': 'Mississippi',
          'stateCode': 'MS',
          'postalCode': '29112',
          'country': 'United States',
        },
        'company': {
          'name': 'Dooley, Kozey and Cronin',
          'title': 'Sales Manager',
          'department': 'Engineering',
        },
      };

      final customer = Customer.fromJson(json);

      expect(customer.id, 1);
      expect(customer.fullName, 'Emily Johnson');
      expect(customer.initials, 'EJ');
      expect(customer.company.displayName, 'Dooley, Kozey and Cronin');
      expect(customer.company.displayTitle, 'Sales Manager');
      expect(
        customer.address.formatted,
        '626 Main Street\nPhoenix, MS 29112\nUnited States',
      );
      expect(Customer.fromJson(customer.toJson()), customer);
    });

    test('handles missing and null optional fields safely', () {
      final customer = Customer.fromJson(const {'id': 9});

      expect(customer.id, 9);
      expect(customer.fullName, 'Unknown Customer');
      expect(customer.initials, '?');
      expect(customer.company.displayName, 'No company listed');
      expect(customer.company.displayTitle, 'Not provided');
      expect(customer.address.formatted, 'Not provided');
    });

    test('CustomerPage parses list and metadata', () {
      final page = CustomerPage.fromJson({
        'users': [
          {'id': 1, 'firstName': 'A', 'lastName': 'B'},
          {'id': 2, 'firstName': 'C', 'lastName': 'D'},
        ],
        'total': 208,
        'skip': 0,
        'limit': 20,
      });

      expect(page.customers, hasLength(2));
      expect(page.total, 208);
      expect(page.skip, 0);
      expect(page.limit, 20);
      expect(CustomerPage.fromJson(page.toJson()).customers, hasLength(2));
    });
  });
}

