import 'package:vegetable_product_delivery_app/src/features/bulk_orders/presentation/pages/bulk_order_screen.dart';
import 'package:flutter/material.dart';

class OrdersTabWrapper extends StatelessWidget {
  const OrdersTabWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return const BulkOrderScreen(isFromTab: true);
  }
}
