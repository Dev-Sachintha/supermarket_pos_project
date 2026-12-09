import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../data/repositories/pos_repository.dart';
import '../checkout/checkout_screen.dart';
import '../produce/produce_screen.dart';
import '../payments/payment_screen.dart';
import '../inventory/inventory_screen.dart';

class PosShell extends StatefulWidget {
  const PosShell({super.key, required this.repository, required this.config});
  final PosRepository repository;
  final AppConfig config;

  @override
  State<PosShell> createState() => _PosShellState();
}

class _PosShellState extends State<PosShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      CheckoutScreen(repository: widget.repository),
      ProduceScreen(repository: widget.repository),
      PaymentScreen(repository: widget.repository),
      InventoryScreen(repository: widget.repository),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: index, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: 'POS'),
          NavigationDestination(icon: Icon(Icons.scale_outlined), selectedIcon: Icon(Icons.scale), label: 'PLU'),
          NavigationDestination(icon: Icon(Icons.payments_outlined), selectedIcon: Icon(Icons.payments), label: 'Payment'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Inventory'),
        ],
      ),
    );
  }
}
