import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../data/models/customer.dart';
import '../providers/customer_detail_provider.dart';
import 'customer_avatar.dart';
import 'error_state_view.dart';
import 'offline_banner.dart';

/// Reusable detail body shared by mobile [CustomerDetailScreen] and the
/// tablet/web master-detail split pane.
class CustomerDetailContent extends ConsumerWidget {
  const CustomerDetailContent({
    super.key,
    required this.customerId,
    this.previewCustomer,
  });

  final int customerId;
  final Customer? previewCustomer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(customerDetailProvider(customerId));

    return detailAsync.when(
      loading: () => _buildLoading(context),
      error: (error, _) {
        final appError = error is AppException
            ? error
            : const AppException(
                type: AppErrorType.unknown,
                message: 'Could not load customer details. Please try again.',
              );
        return ErrorStateView(
          error: appError,
          onRetry: () => ref.invalidate(customerDetailProvider(customerId)),
        );
      },
      data: (result) => _CustomerDetailBody(
        customer: result.customer,
        isFromCache: result.isFromCache,
        onRetry: () => ref.invalidate(customerDetailProvider(customerId)),
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (previewCustomer != null) ...[
              CustomerAvatar(
                imageUrl: previewCustomer!.imageUrl,
                initials: previewCustomer!.initials,
                radius: 36,
              ),
              const SizedBox(height: 12),
              Text(
                previewCustomer!.fullName,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
            ],
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              'Loading customer details...',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerDetailBody extends StatelessWidget {
  const _CustomerDetailBody({
    required this.customer,
    required this.isFromCache,
    required this.onRetry,
  });

  final Customer customer;
  final bool isFromCache;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isFromCache) ...[
                OfflineBanner(
                  message: 'Offline — showing saved customer details.',
                  onRetry: onRetry,
                ),
                const SizedBox(height: 16),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CustomerAvatar(
                        imageUrl: customer.imageUrl,
                        initials: customer.initials,
                        radius: 38,
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer.fullName,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              customer.company.displayTitle,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              customer.company.displayName,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (customer.role.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  customer.role.toUpperCase(),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSecondaryContainer,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _DetailSectionCard(
                title: 'Contact Information',
                children: [
                  _DetailRow(
                    icon: Icons.phone_outlined,
                    label: 'Phone',
                    value: customer.phone.isEmpty
                        ? 'Not provided'
                        : customer.phone,
                  ),
                  const Divider(height: 24),
                  _DetailRow(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: customer.email.isEmpty
                        ? 'Not provided'
                        : customer.email,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _DetailSectionCard(
                title: 'Company & Role',
                children: [
                  _DetailRow(
                    icon: Icons.business_outlined,
                    label: 'Company',
                    value: customer.company.displayName,
                  ),
                  const Divider(height: 24),
                  _DetailRow(
                    icon: Icons.badge_outlined,
                    label: 'Job Title',
                    value: customer.company.displayTitle,
                  ),
                  if (customer.company.department.isNotEmpty) ...[
                    const Divider(height: 24),
                    _DetailRow(
                      icon: Icons.workspaces_outline,
                      label: 'Department',
                      value: customer.company.department,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              _DetailSectionCard(
                title: 'Address',
                children: [
                  _DetailRow(
                    icon: Icons.location_on_outlined,
                    label: 'Mailing Address',
                    value: customer.address.formatted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  const _DetailSectionCard({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: colorScheme.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              SelectableText(
                value,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

