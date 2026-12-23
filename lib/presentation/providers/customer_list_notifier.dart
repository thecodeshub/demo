import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/debouncer.dart';
import '../../data/models/customer.dart';
import '../../data/models/customer_page.dart';
import '../../domain/repositories/customer_repository.dart';
import 'customer_providers.dart';

/// Immutable UI state for the Customer Directory list screen.
class CustomerListState {
  const CustomerListState({
    this.customers = const [],
    this.total = 0,
    this.query = '',
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.isShowingCachedData = false,
    this.cachedAt,
    this.error,
    this.loadMoreError,
    this.refreshError,
    this.selectedCustomerId,
  });

  factory CustomerListState.initial() => const CustomerListState(
        isLoading: true,
      );

  final List<Customer> customers;
  final int total;
  final String query;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isRefreshing;
  final bool isShowingCachedData;
  final DateTime? cachedAt;
  final AppException? error;
  final AppException? loadMoreError;
  final AppException? refreshError;
  final int? selectedCustomerId;

  bool get hasMore => customers.length < total;
  bool get isEmpty => !isLoading && error == null && customers.isEmpty;
  bool get isSearching => query.trim().isNotEmpty;

  CustomerListState copyWith({
    List<Customer>? customers,
    int? total,
    String? query,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isRefreshing,
    bool? isShowingCachedData,
    DateTime? cachedAt,
    bool clearCachedAt = false,
    AppException? error,
    bool clearError = false,
    AppException? loadMoreError,
    bool clearLoadMoreError = false,
    AppException? refreshError,
    bool clearRefreshError = false,
    int? selectedCustomerId,
    bool clearSelectedCustomerId = false,
  }) {
    return CustomerListState(
      customers: customers ?? this.customers,
      total: total ?? this.total,
      query: query ?? this.query,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isShowingCachedData: isShowingCachedData ?? this.isShowingCachedData,
      cachedAt: clearCachedAt ? null : (cachedAt ?? this.cachedAt),
      error: clearError ? null : (error ?? this.error),
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
      refreshError:
          clearRefreshError ? null : (refreshError ?? this.refreshError),
      selectedCustomerId: clearSelectedCustomerId
          ? null
          : (selectedCustomerId ?? this.selectedCustomerId),
    );
  }
}

/// Manages directory loading, pagination, pull-to-refresh, debounced search,
/// stale-response cancellation, and offline cache fallback.
class CustomerListNotifier extends Notifier<CustomerListState> {
  late CustomerRepository _repository;
  late Debouncer _debouncer;
  int _requestId = 0;

  @override
  CustomerListState build() {
    _repository = ref.watch(customerRepositoryProvider);
    _debouncer = Debouncer(delay: ref.watch(searchDebounceDurationProvider));
    ref.onDispose(_debouncer.dispose);

    // Trigger initial fetch right after the provider finishes building.
    Future.microtask(loadInitial);
    return CustomerListState.initial();
  }

  /// Loads the first page of customers (or current search query).
  Future<void> loadInitial() async {
    final activeQuery = state.query.trim();
    final requestId = ++_requestId;

    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      isRefreshing: false,
      clearError: true,
      clearLoadMoreError: true,
      clearRefreshError: true,
    );

    try {
      final page = await _fetchPage(query: activeQuery, skip: 0);
      if (!ref.mounted || requestId != _requestId) return;

      state = state.copyWith(
        customers: page.customers,
        total: page.total,
        isLoading: false,
        isShowingCachedData: false,
        clearCachedAt: true,
        clearError: true,
        clearLoadMoreError: true,
      );
    } on AppException catch (e) {
      if (!ref.mounted || requestId != _requestId) return;

      // For the default directory view, fall back to cached customers offline.
      if (activeQuery.isEmpty && e.isNetworkIssue) {
        final cached = await _repository.getCachedCustomers();
        if (!ref.mounted || requestId != _requestId) return;

        if (cached != null) {
          state = state.copyWith(
            customers: cached.page.customers,
            total: cached.page.customers.length,
            isLoading: false,
            isShowingCachedData: true,
            cachedAt: cached.cachedAt,
            error: null,
            clearError: true,
          );
          return;
        }
      }

      state = state.copyWith(
        customers: const [],
        total: 0,
        isLoading: false,
        isShowingCachedData: false,
        clearCachedAt: true,
        error: e,
      );
    } catch (_) {
      if (!ref.mounted || requestId != _requestId) return;
      state = state.copyWith(
        customers: const [],
        total: 0,
        isLoading: false,
        isShowingCachedData: false,
        clearCachedAt: true,
        error: const AppException(
          type: AppErrorType.unknown,
          message: 'Something went wrong while loading customers.',
        ),
      );
    }
  }

  /// Appends the next page of 20 customers if available.
  Future<void> loadMore() async {
    if (state.isLoading ||
        state.isLoadingMore ||
        state.isRefreshing ||
        state.isShowingCachedData ||
        !state.hasMore) {
      return;
    }

    final activeQuery = state.query.trim();
    final nextSkip = state.customers.length;
    final requestId = _requestId;

    state = state.copyWith(
      isLoadingMore: true,
      clearLoadMoreError: true,
    );

    try {
      final page = await _fetchPage(query: activeQuery, skip: nextSkip);
      if (!ref.mounted || requestId != _requestId) return;

      final existingIds = state.customers.map((c) => c.id).toSet();
      final newUnique = page.customers
          .where((customer) => existingIds.add(customer.id))
          .toList(growable: false);
      final combined = List<Customer>.unmodifiable([
        ...state.customers,
        ...newUnique,
      ]);

      state = state.copyWith(
        customers: combined,
        total: page.total,
        isLoadingMore: false,
        clearLoadMoreError: true,
      );

      // Update cache with the latest cumulative list for offline browsing.
      if (activeQuery.isEmpty && newUnique.isNotEmpty) {
        unawaited(
          _repository.cacheCustomers(
            CustomerPage(
              customers: combined,
              total: page.total,
              skip: 0,
              limit: combined.length,
            ),
          ),
        );
      }
    } on AppException catch (e) {
      if (!ref.mounted || requestId != _requestId) return;
      state = state.copyWith(
        isLoadingMore: false,
        loadMoreError: e,
      );
    } catch (_) {
      if (!ref.mounted || requestId != _requestId) return;
      state = state.copyWith(
        isLoadingMore: false,
        loadMoreError: const AppException(
          type: AppErrorType.unknown,
          message: 'Could not load more customers.',
        ),
      );
    }
  }

  /// Refreshes the current directory or search results via pull-to-refresh.
  Future<void> refresh() async {
    _debouncer.cancel();
    final activeQuery = state.query.trim();
    final requestId = ++_requestId;

    state = state.copyWith(
      isRefreshing: true,
      isLoadingMore: false,
      clearLoadMoreError: true,
      clearRefreshError: true,
    );

    try {
      final page = await _fetchPage(query: activeQuery, skip: 0);
      if (!ref.mounted || requestId != _requestId) return;

      state = state.copyWith(
        customers: page.customers,
        total: page.total,
        isLoading: false,
        isRefreshing: false,
        isShowingCachedData: false,
        clearCachedAt: true,
        clearError: true,
        clearRefreshError: true,
      );
    } on AppException catch (e) {
      if (!ref.mounted || requestId != _requestId) return;

      // Preserve currently visible items during pull-to-refresh failure.
      if (state.customers.isNotEmpty) {
        state = state.copyWith(
          isRefreshing: false,
          isShowingCachedData:
              state.isShowingCachedData || (activeQuery.isEmpty && e.isNetworkIssue),
          refreshError: e,
        );
      } else {
        state = state.copyWith(
          isRefreshing: false,
          isLoading: false,
          error: e,
        );
      }
    } catch (_) {
      if (!ref.mounted || requestId != _requestId) return;
      const fallback = AppException(
        type: AppErrorType.unknown,
        message: 'Could not refresh customers. Please try again.',
      );
      if (state.customers.isNotEmpty) {
        state = state.copyWith(isRefreshing: false, refreshError: fallback);
      } else {
        state = state.copyWith(
          isRefreshing: false,
          isLoading: false,
          error: fallback,
        );
      }
    }
  }

  /// Updates the search query and debounces the API call until typing pauses.
  void onSearchChanged(String rawQuery) {
    final trimmed = rawQuery.trim();
    if (trimmed == state.query.trim() && !state.isLoading) {
      return;
    }

    state = state.copyWith(
      query: rawQuery,
      clearError: true,
      clearLoadMoreError: true,
      clearRefreshError: true,
    );

    _debouncer.cancel();

    // Clearing the query resets straight back to the full list immediately.
    if (trimmed.isEmpty) {
      unawaited(loadInitial());
      return;
    }

    _debouncer.run(() {
      if (!ref.mounted) return;
      unawaited(loadInitial());
    });
  }

  void clearSearch() {
    _debouncer.cancel();
    if (state.query.isEmpty) return;
    state = state.copyWith(query: '');
    unawaited(loadInitial());
  }

  Future<void> retry() => loadInitial();

  void clearRefreshError() {
    if (state.refreshError != null) {
      state = state.copyWith(clearRefreshError: true);
    }
  }

  void selectCustomer(int? customerId) {
    if (customerId == null) {
      state = state.copyWith(clearSelectedCustomerId: true);
    } else {
      state = state.copyWith(selectedCustomerId: customerId);
    }
  }

  Future<CustomerPage> _fetchPage({
    required String query,
    required int skip,
  }) {
    if (query.isNotEmpty) {
      return _repository.searchCustomers(
        query: query,
        limit: ApiConstants.pageSize,
        skip: skip,
      );
    }
    return _repository.getCustomers(
      limit: ApiConstants.pageSize,
      skip: skip,
    );
  }
}

final customerListProvider =
    NotifierProvider<CustomerListNotifier, CustomerListState>(
  CustomerListNotifier.new,
);

