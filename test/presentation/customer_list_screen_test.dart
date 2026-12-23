import 'package:demo/app.dart';
import 'package:demo/core/errors/app_exception.dart';
import 'package:demo/data/models/customer_page.dart';
import 'package:demo/presentation/providers/customer_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_customer_repository.dart';

Widget _buildTestApp(
  FakeCustomerRepository repository, {
  Duration debounce = const Duration(milliseconds: 20),
}) {
  return ProviderScope(
    overrides: [
      customerRepositoryProvider.overrideWithValue(repository),
      searchDebounceDurationProvider.overrideWithValue(debounce),
    ],
    child: const CustomerDirectoryApp(),
  );
}

void main() {
  group('CustomerListScreen & CustomerDetailScreen', () {
    testWidgets('renders customer list and navigates to detail screen on tap',
        (tester) async {
      final customer = buildTestCustomer(
        id: 1,
        firstName: 'Emily',
        lastName: 'Johnson',
        email: 'emily.johnson@x.dummyjson.com',
        phone: '+81 965-431-3024',
        companyName: 'Dooley, Kozey and Cronin',
        jobTitle: 'Sales Manager',
        street: '626 Main Street',
        city: 'Phoenix',
        stateCode: 'MS',
        postalCode: '29112',
        country: 'United States',
      );

      final fakeRepo = FakeCustomerRepository(
        onGetCustomers: (limit, skip) async => CustomerPage(
          customers: [customer],
          total: 1,
          skip: 0,
          limit: limit,
        ),
        onGetCustomerById: (id) async => customer,
      );

      // Use a phone-sized viewport so tapping pushes CustomerDetailScreen.
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(fakeRepo));
      await tester.pumpAndSettle();

      // List screen displays full name, email, and company name.
      expect(find.text('Emily Johnson'), findsOneWidget);
      expect(find.text('emily.johnson@x.dummyjson.com'), findsOneWidget);
      expect(find.text('Dooley, Kozey and Cronin'), findsOneWidget);

      // Tapping opens detail screen showing phone, address, company, and job title.
      await tester.tap(find.text('Emily Johnson'));
      await tester.pumpAndSettle();

      expect(fakeRepo.detailCalls, [1]);
      expect(find.text('+81 965-431-3024'), findsOneWidget);
      expect(find.text('Sales Manager'), findsWidgets);
      expect(find.text('Dooley, Kozey and Cronin'), findsWidgets);
      expect(
        find.text('626 Main Street\nPhoenix, MS 29112\nUnited States'),
        findsOneWidget,
      );
    });

    testWidgets('shows offline error state and recovers when tapping Retry',
        (tester) async {
      var fail = true;
      final fakeRepo = FakeCustomerRepository(
        onGetCustomers: (limit, skip) async {
          if (fail) {
            throw const AppException(
              type: AppErrorType.noInternet,
              message: 'No internet connection. Please check your network.',
            );
          }
          return CustomerPage(
            customers: [buildTestCustomer(id: 1, firstName: 'Grace', lastName: 'Hopper')],
            total: 1,
            skip: 0,
            limit: limit,
          );
        },
      );

      await tester.pumpWidget(_buildTestApp(fakeRepo));
      await tester.pumpAndSettle();

      expect(find.text('No internet connection'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Grace Hopper'), findsOneWidget);
    });

    testWidgets('shows empty state when search returns no matches',
        (tester) async {
      final fakeRepo = FakeCustomerRepository(
        onGetCustomers: (limit, skip) async => CustomerPage(
          customers: [buildTestCustomer(id: 1, firstName: 'Emily', lastName: 'Johnson')],
          total: 1,
          skip: 0,
          limit: limit,
        ),
        onSearchCustomers: (query, limit, skip) async => const CustomerPage(
          customers: [],
          total: 0,
          skip: 0,
          limit: 20,
        ),
      );

      await tester.pumpWidget(_buildTestApp(fakeRepo));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'zzzzzz');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('No customers found'), findsOneWidget);
      expect(find.text('Clear search'), findsOneWidget);

      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();

      expect(find.text('Emily Johnson'), findsOneWidget);
    });

    testWidgets('uses split master-detail layout on tablet/web widths',
        (tester) async {
      final customer = buildTestCustomer(
        id: 1,
        firstName: 'Ada',
        lastName: 'Lovelace',
        phone: '+44 20 7946 0958',
        companyName: 'Analytical Engines',
        jobTitle: 'Chief Architect',
      );
      final fakeRepo = FakeCustomerRepository(
        onGetCustomers: (limit, skip) async => CustomerPage(
          customers: [customer],
          total: 1,
          skip: 0,
          limit: limit,
        ),
        onGetCustomerById: (id) async => customer,
      );

      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(fakeRepo));
      await tester.pumpAndSettle();

      expect(find.text('Select a customer'), findsOneWidget);

      await tester.tap(find.text('Ada Lovelace'));
      await tester.pumpAndSettle();

      // Detail appears inline beside the list on wide layouts.
      expect(find.text('Ada Lovelace'), findsWidgets);
      expect(find.text('+44 20 7946 0958'), findsOneWidget);
      expect(find.text('Chief Architect'), findsWidgets);
    });
  });
}

