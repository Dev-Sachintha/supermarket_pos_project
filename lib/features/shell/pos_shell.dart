import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../data/repositories/pos_repository.dart';
import '../auth/auth_service.dart';
import '../auth/staff_management_screen.dart';
import '../checkout/checkout_screen.dart';
import '../produce/produce_screen.dart';
import '../payments/payment_screen.dart';
import '../inventory/inventory_screen.dart';

class PosShell extends StatefulWidget {
  const PosShell({
    super.key,
    required this.repository,
    required this.config,
    required this.profile,
    required this.onLogout,
  });

  final PosRepository repository;
  final AppConfig config;
  final StaffProfile profile;
  final Future<void> Function() onLogout;

  @override
  State<PosShell> createState() => _PosShellState();
}

class _PosShellState extends State<PosShell> {
  int index = 0;
  bool _isLoggingOut = false;

  bool get _isAdmin =>
      widget.profile.role.trim().toLowerCase() == 'admin';

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);

    try {
      await widget.onLogout();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logout failed: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      CheckoutScreen(repository: widget.repository),
      ProduceScreen(repository: widget.repository),
      PaymentScreen(repository: widget.repository),
      InventoryScreen(repository: widget.repository),
    ];

    final destinations = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.point_of_sale_outlined),
        selectedIcon: Icon(Icons.point_of_sale),
        label: 'POS',
      ),
      const NavigationDestination(
        icon: Icon(Icons.scale_outlined),
        selectedIcon: Icon(Icons.scale),
        label: 'PLU',
      ),
      const NavigationDestination(
        icon: Icon(Icons.payments_outlined),
        selectedIcon: Icon(Icons.payments),
        label: 'Payment',
      ),
      const NavigationDestination(
        icon: Icon(Icons.inventory_2_outlined),
        selectedIcon: Icon(Icons.inventory_2),
        label: 'Inventory',
      ),
    ];

    if (_isAdmin) {
      pages.add(
        StaffManagementScreen(profile: widget.profile),
      );

      destinations.add(
        const NavigationDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people),
          label: 'Staff',
        ),
      );
    }

    if (index >= pages.length) {
      index = 0;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('FreshMart POS'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              child: Text(
                '${widget.profile.displayName} '
                '(${widget.profile.role.toUpperCase()})',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _isLoggingOut ? null : _logout,
            icon: _isLoggingOut
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: index,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) {
          setState(() => index = value);
        },
        destinations: destinations,
      ),
    );
  }
}
