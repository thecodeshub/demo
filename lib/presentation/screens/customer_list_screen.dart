import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/customer.dart';
import '../providers/customer_list_notifier.dart';
import '../providers/theme_provider.dart';
import '../widgets/customer_detail_content.dart';
import '../widgets/customer_list_tile.dart';
import '../widgets/customer_search_bar.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/error_state_view.dart';
import '../widgets/offline_banner.dart';
import 'customer_detail_screen.dart';

/// Primary Customer Directory screen supporting search, pagination,
/// pull-to-refresh, offline caching banner, dark mode toggle, and a
/// responsive master-detail layout for tablets and web viewports.
class CustomerListScreen extends ConsumerStatefulWidget {
  const CustomerListScreen({super.key});

  static const double tabletBreakpoint = 840;
  static const double _loadMoreThreshold = 240;

  @override
  ConsumerState<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends ConsumerState<CustomerListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >=
        position.maxScrollExtent - CustomerListScreen._loadMoreThreshold) {
      ref.read(customerListProvider.notifier).loadMore();
    }
  }

  void _onCustomerTap(Customer customer, {required bool isWideLayout}) {
    final notifier = ref.read(customerListProvider.notifier);
    notifier.selectCustomer(customer.id);

    if (!isWideLayout) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CustomerDetailScreen(
            customerId: customer.id,
            previewCustomer: customer,
          ),
        ),
      );
    }
  }

  void _handleClearSearch() {
    _searchController.clear();
    ref.read(customerListProvider.notifier).clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customerListProvider);
    final notifier = ref.read(customerListProvider.notifier);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Keep text field synced if search is cleared externally.
    ref.listen<CustomerListState>(customerListProvider, (previous, next) {
      if (next.query.isEmpty && _searchController.text.isNotEmpty) {
        _searchController.clear();
      }
      final refreshError = next.refreshError;
      if (refreshError != null && refreshError != previous?.refreshError) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(refreshError.message),
              action: SnackBarAction(
                label: 'Retry',
                onPressed: notifier.refresh,
              ),
            ),
          );
        notifier.clearRefreshError();
      }
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideLayout =
            constraints.maxWidth >= CustomerListScreen.tabletBreakpoint;

        final listPane = _buildListPane(
          context: context,
          state: state,
          notifier: notifier,
          isWideLayout: isWideLayout,
        );

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Text(
                  'Customers',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                if (!state.isLoading && state.total > 0) ...[
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${state.total}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              IconButton(
                tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
                onPressed: () =>
                    ref.read(themeModeProvider.notifier).toggle(theme.brightness),
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                ),
              ),
              const SizedBox(width: 4),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(
                height: 1,
                color: theme.colorScheme.outlineVariant,
              ),
            ),
          ),
          body: isWideLayout
              ? Row(
                  children: [
                    SizedBox(width: 410, child: listPane),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: _buildDetailPane(context, state),
                    ),
                  ],
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: listPane,
                  ),
                ),
        );
      },
    );
  }

  Widget _buildListPane({
    required BuildContext context,
    required CustomerListState state,
    required CustomerListNotifier notifier,
    required bool isWideLayout,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: CustomerSearchBar(
            controller: _searchController,
            onChanged: notifier.onSearchChanged,
            onClear: _handleClearSearch,
          ),
        ),
        if (state.isShowingCachedData)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: OfflineBanner(
              message: _cachedBannerMessage(state.cachedAt),
              onRetry: notifier.retry,
            ),
          ),
        Expanded(
          child: _buildListBody(
            context: context,
            state: state,
            notifier: notifier,
            isWideLayout: isWideLayout,
          ),
        ),
      ],
    );
  }

  Widget _buildListBody({
    required BuildContext context,
    required CustomerListState state,
    required CustomerListNotifier notifier,
    required bool isWideLayout,
  }) {
    if (state.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Loading customers...'),
          ],
        ),
      );
    }

    if (state.error != null) {
      return RefreshIndicator(
        onRefresh: notifier.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: ErrorStateView(
                error: state.error!,
                onRetry: notifier.retry,
              ),
            ),
          ],
        ),
      );
    }

    if (state.isEmpty) {
      return RefreshIndicator(
        onRefresh: notifier.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyStateView(
                query: state.query,
                onClearSearch: state.isSearching ? _handleClearSearch : null,
              ),
            ),
          ],
        ),
      );
    }

    final showFooter =
        state.isLoadingMore || state.loadMoreError != null || !state.hasMore;
    final itemCount = state.customers.length + (showFooter ? 1 : 0);

    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= state.customers.length) {
            return _PaginationFooter(
              state: state,
              onRetryLoadMore: notifier.loadMore,
            );
          }

          final customer = state.customers[index];
          return CustomerListTile(
            customer: customer,
            isSelected: isWideLayout && state.selectedCustomerId == customer.id,
            onTap: () => _onCustomerTap(customer, isWideLayout: isWideLayout),
          );
        },
      ),
    );
  }

  Widget _buildDetailPane(BuildContext context, CustomerListState state) {
    final selectedId = state.selectedCustomerId;
    if (selectedId == null) {
      final theme = Theme.of(context);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_search_outlined,
                size: 52,
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 14),
              Text(
                'Select a customer',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose a customer from the directory to view their contact details, role, and address.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    Customer? preview;
    for (final c in state.customers) {
      if (c.id == selectedId) {
        preview = c;
        break;
      }
    }

    return CustomerDetailContent(
      key: ValueKey<int>(selectedId),
      customerId: selectedId,
      previewCustomer: preview,
    );
  }

  String _cachedBannerMessage(DateTime? cachedAt) {
    if (cachedAt == null) {
      return 'Offline — showing last saved customers.';
    }
    final hour = cachedAt.hour.toString().padLeft(2, '0');
    final minute = cachedAt.minute.toString().padLeft(2, '0');
    return 'Offline — showing saved list from $hour:$minute.';
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.state,
    required this.onRetryLoadMore,
  });

  final CustomerListState state;
  final VoidCallback onRetryLoadMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    if (state.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: Column(
            children: [
              Text(
                state.loadMoreError!.message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: onRetryLoadMore,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Retry loading more'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.isShowingCachedData) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: Text(
            'Reconnect to load more customers',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Text(
          'Showing all ${state.customers.length} customers',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

