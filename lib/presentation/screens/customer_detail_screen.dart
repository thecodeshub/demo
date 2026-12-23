import 'package:flutter/material.dart';

import '../../data/models/customer.dart';
import '../widgets/customer_detail_content.dart';

/// Full-screen customer detail view pushed on mobile / narrow viewports.
class CustomerDetailScreen extends StatelessWidget {
  const CustomerDetailScreen({
    super.key,
    required this.customerId,
    this.previewCustomer,
  });

  final int customerId;
  final Customer? previewCustomer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(previewCustomer?.fullName ?? 'Customer Details'),
      ),
      body: CustomerDetailContent(
        customerId: customerId,
        previewCustomer: previewCustomer,
      ),
    );
  }
}

