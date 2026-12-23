import 'package:flutter/material.dart';

/// Displayed when a search or initial load returns zero customers.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.query,
    this.onClearSearch,
  });

  final String query;
  final VoidCallback? onClearSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSearch = query.trim().isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSearch ? Icons.search_off_rounded : Icons.people_outline_rounded,
                  size: 36,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isSearch ? 'No customers found' : 'No customers yet',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                isSearch
                    ? 'We couldn\'t find anyone matching "${query.trim()}". Try another name.'
                    : 'Pull down to refresh and check for new customers.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (isSearch && onClearSearch != null) ...[
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: onClearSearch,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Clear search'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

