import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/pos_repository.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.repository});
  final PosRepository repository;
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  Map<String, double> stats = {};
  List<Map<String, Object?>> batches = [];
  bool loading = true;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final s = await widget.repository.getDashboardStats();
    final b = await widget.repository.getInventoryBatches();
    if (!mounted) return;
    setState(() { stats = s; batches = b; loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Store Manager Dashboard')),
      body: loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            _metric('Daily Sales', '\$${(stats['sales'] ?? 0).toStringAsFixed(2)}', Icons.trending_up),
            const SizedBox(width: 8),
            _metric('Near Expiry', '${stats['expiring']?.toInt() ?? 0} items', Icons.warning_amber),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            _metric('Low Stock', '${stats['lowStock']?.toInt() ?? 0} items', Icons.inventory_2),
            const SizedBox(width: 8),
            _metric('Profit Margin', '—', Icons.analytics),
          ]),
          const SizedBox(height: 20),
          const Text('BATCH EXPIRY ALERTS · FIFO', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          ...batches.map((batch) {
            final expiry = DateTime.tryParse(batch['expiry_date'] as String? ?? '');
            final hours = expiry == null ? null : expiry.difference(DateTime.now()).inHours;
            final urgent = hours != null && hours <= 24;
            return Card(child: ListTile(
              leading: Icon(Icons.inventory_2, color: urgent ? Colors.red : Colors.orange),
              title: Text(batch['product_name'] as String? ?? 'Product'),
              subtitle: Text('Batch ${batch['batch_code']} · Qty ${batch['quantity']} · ${expiry == null ? 'Expiry unknown' : DateFormat('dd MMM yyyy HH:mm').format(expiry)}'),
              trailing: TextButton(onPressed: () => _markdown(batch), child: const Text('Mark down 40%')),
            ));
          }),
          const SizedBox(height: 16),
          const Text('LOW STOCK & REORDER ALERTS', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Card(child: ListTile(
            leading: Icon(Icons.warning_amber, color: Colors.orange),
            title: Text('Almond Milk Unsweetened 1L'),
            subtitle: Text('5 units remaining · Reorder suggested'),
          )),
          const Card(child: ListTile(
            leading: Icon(Icons.warning_amber, color: Colors.orange),
            title: Text('Cheddar Cheese Block 250g'),
            subtitle: Text('9 units remaining · Monitor stock'),
          )),
          const SizedBox(height: 12),
          const Text('Sales and profit trend chart will populate when the store has transaction history and cost data.', style: TextStyle(color: Colors.black54)),
        ]),
      ),
    );
  }

  Widget _metric(String title, String value, IconData icon) => Expanded(child: Card(child: Padding(
    padding: const EdgeInsets.all(12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: AppTheme.green),
      const SizedBox(height: 8),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 19)),
      Text(title, style: const TextStyle(color: Colors.black54, fontSize: 12)),
    ]),
  )));

  void _markdown(Map<String, Object?> batch) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('40% markdown preview for ${batch['product_name']}. Approval and price update are not enabled in this starter build.')),
    );
  }
}
