import 'dart:async';

import 'package:demo/core/errors/app_exception.dart';
import 'package:demo/data/models/customer_page.dart';
import 'package:demo/domain/repositories/customer_repository.dart';
import 'package:demo/presentation/providers/customer_list_notifier.dart';
import 'package:demo/presentation/providers/customer_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_customer_repository.dart';

Future<void> _pumpEventQueue() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  group('CustomerListNotifier', () {
    test('loads first page and paginates without duplicates', () async {
      final firstPage = List.generate(
        20,
        (i) => buildTestCustomer(id: i + 1, firstName: 'User${i + 1}'),
      );
      final secondPage = [
        // Duplicate ID 20 should be ignored during merge.
        buildTestCustomer(id: 20, firstName: 'User20'),
        buildTestCustomer(id: 21, firstName: 'User21'),
      ];

      final fakeRepo = FakeCustomerRepository(
        onGetCustomers: (limit, skip) async {
          if (skip == 0) {
            return CustomerPage(
              customers: firstPage,
              total: 21,
              skip: 0,
              limit: limit,
            );
          }
          return CustomerPage(
            customers: secondPage,
            total: 21,
            skip: skip,
            limit: limit,
          );
        },
      );

      final container = ProviderContainer(
        overrides: [
          customerRepositoryProvider.overrideWithValue(fakeRepo),
          searchDebounceDurationProvider
              .overrideWithValue(const Duration(milliseconds: 20)),
        ],
      );
      addTearDown(container.dispose);

      // Subscribe so the provider executes its initial microtask.
      container.read(customerListProvider);
      await _pumpEventQueue();

      var state = container.read(customerListProvider);
      expect(state.isLoading, isFalse);
      expect(state.customers, hasLength(20));
      expect(state.hasMore, isTrue);

      await container.read(customerListProvider.notifier).loadMore();
      state = container.read(customerListProvider);

      expect(fakeRepo.skipCalls, [0, 20]);
      expect(state.customers, hasLength(21));
      expect(state.hasMore, isFalse);
      expect(fakeRepo.cacheWriteCount, 1);
    });

    test('debounces rapid search input to a single API call', () async {
      final fakeRepo = FakeCustomerRepository(
        onSearchCustomers: (query, limit, skip) async => CustomerPage(
          customers: [buildTestCustomer(id: 10, firstName: 'John')],
          total: 1,
          skip: 0,
          limit: limit,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          customerRepositoryProvider.overrideWithValue(fakeRepo),
          searchDebounceDurationProvider
              .overrideWithValue(const Duration(milliseconds: 40)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(customerListProvider.notifier);
      await _pumpEventQueue();

      notifier.onSearchChanged('j');
      notifier.onSearchChanged('jo');
      notifier.onSearchChanged('joh');
      notifier.onSearchChanged('john');

      expect(fakeRepo.searchCalls, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(fakeRepo.searchCalls, ['john']);
      expect(container.read(customerListProvider).customers.single.firstName, 'John');
    });

    test('ignores stale out-of-order search responses', () async {
      final slowCompleter = Completer<CustomerPage>();
      final fakeRepo = FakeCustomerRepository(
        onSearchCustomers: (query, limit, skip) {
          if (query == 'first') {
            return slowCompleter.future;
          }
          return Future.value(
            CustomerPage(
              customers: [buildTestCustomer(id: 2, firstName: 'Fresh')],
              total: 1,
              skip: 0,
              limit: limit,
            ),
          );
        },
      );

      final container = ProviderContainer(
        overrides: [
          customerRepositoryProvider.overrideWithValue(fakeRepo),
          searchDebounceDurationProvider
              .overrideWithValue(const Duration(milliseconds: 10)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(customerListProvider.notifier);
      await _pumpEventQueue();

      notifier.onSearchChanged('first');
      await Future<void>.delayed(const Duration(milliseconds: 25));

      notifier.onSearchChanged('second');
      await Future<void>.delayed(const Duration(milliseconds: 25));

      // Now complete the older request after the newer one already finished.
      slowCompleter.complete(
        CustomerPage(
          customers: [buildTestCustomer(id: 1, firstName: 'Stale')],
          total: 1,
          skip: 0,
          limit: 20,
        ),
      );
      await _pumpEventQueue();

      final state = container.read(customerListProvider);
      expect(state.customers.single.firstName, 'Fresh');
    });

    test('falls back to cached customers when offline', () async {
      final cachedCustomer = buildTestCustomer(id: 7, firstName: 'Cached');
      final fakeRepo = FakeCustomerRepository(
        onGetCustomers: (limit, skip) async {
          throw const AppException(
            type: AppErrorType.noInternet,
            message: 'No internet connection.',
          );
        },
        cachedSnapshot: CachedCustomerSnapshot(
          page: CustomerPage(
            customers: [cachedCustomer],
            total: 1,
            skip: 0,
            limit: 20,
          ),
          cachedAt: DateTime(2026, 12, 23, 14, 0),
        ),
      );

      final container = ProviderContainer(
        overrides: [
          customerRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      container.read(customerListProvider);
      await _pumpEventQueue();

      final state = container.read(customerListProvider);
      expect(state.isShowingCachedData, isTrue);
      expect(state.error, isNull);
      expect(state.customers.single.firstName, 'Cached');
    });

    test('surfaces offline error when cache is empty and recovers on retry',
        () async {
      var shouldFail = true;
      final fakeRepo = FakeCustomerRepository(
        onGetCustomers: (limit, skip) async {
          if (shouldFail) {
            throw const AppException(
              type: AppErrorType.noInternet,
              message: 'No internet connection.',
            );
          }
          return CustomerPage(
            customers: [buildTestCustomer(id: 1, firstName: 'Recovered')],
            total: 1,
            skip: 0,
            limit: limit,
          );
        },
      );

      final container = ProviderContainer(
        overrides: [
          customerRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      container.read(customerListProvider);
      await _pumpEventQueue();

      var state = container.read(customerListProvider);
      expect(state.error?.type, AppErrorType.noInternet);
      expect(state.customers, isEmpty);

      shouldFail = false;
      await container.read(customerListProvider.notifier).retry();

      state = container.read(customerListProvider);
      expect(state.error, isNull);
      expect(state.customers.single.firstName, 'Recovered');
    });
  });
}

