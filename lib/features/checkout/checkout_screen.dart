import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/pos_repository.dart';
import '../../models/product.dart';
import '../../models/cart_line.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.repository});
  final PosRepository repository;
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final search = TextEditingController();
  final lines = <CartLine>[];
  List<Product> products = [];
  bool loading = true;
  bool scannerOpen = false;
  final money = NumberFormat.currency(locale: 'en_US', symbol: r'$');

  double get total => lines.fold(0, (sum, line) => sum + line.total);

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final result = await widget.repository.getProducts();
    if (!mounted) return;
    setState(() { products = result; loading = false; });
  }

  void _add(Product product) {
    setState(() {
      final i = lines.indexWhere((e) => e.product.id == product.id);
      if (i < 0) { lines.add(CartLine(product: product, quantity: 1)); }
      else {
        final old = lines[i];
        lines[i] = CartLine(product: product, quantity: old.quantity + 1);
      }
    });
  }

  void _changeQty(int index, double delta) {
    setState(() {
      final old = lines[index];
      final qty = old.quantity + delta;
      if (qty <= 0) { lines.removeAt(index); }
      else { lines[index] = CartLine(product: old.product, quantity: qty); }
    });
  }

  Future<void> _scan(String code) async {
    final product = await widget.repository.findByBarcode(code);
    if (!mounted) return;
    setState(() => scannerOpen = false);
    if (product != null) {
      _add(product);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No product found for barcode $code')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = products.where((p) =>
      p.name.toLowerCase().contains(search.text.toLowerCase()) ||
      p.barcode.contains(search.text)).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('FreshMart · Register 04', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: const Icon(Icons.cloud_done, color: AppTheme.green, size: 16),
              label: const Text('Offline ready', style: TextStyle(fontSize: 11)),
              backgroundColor: const Color(0xFFE4F6ED),
            ),
          ),
        ],
      ),
      body: loading ? const Center(child: CircularProgressIndicator()) :
      Column(children: [
        if (scannerOpen)
          SizedBox(
            height: 190,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: MobileScanner(
                onDetect: (capture) {
                  final code = capture.barcodes.firstOrNull?.rawValue;
                  if (code != null) _scan(code);
                },
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Row(children: [
            Expanded(child: TextField(
              controller: search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search item or barcode…',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            )),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: () => setState(() => scannerOpen = !scannerOpen),
              icon: const Icon(Icons.qr_code_scanner),
              tooltip: 'Scan barcode',
            ),
          ]),
        ),
        SizedBox(
          height: 128,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final p = filtered[i];
              return SizedBox(width: 145, child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _add(p),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(p.category.toUpperCase(), style: const TextStyle(fontSize: 10, color: AppTheme.green, fontWeight: FontWeight.bold)),
                        Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(money.format(p.unitPrice), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                  ),
                ),
              ));
            },
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(children: [
            Text('CURRENT CART', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
            Spacer(),
            Text('Loyalty · 1,240 pts', style: TextStyle(color: AppTheme.green, fontSize: 12)),
          ]),
        ),
        Expanded(child: lines.isEmpty
          ? const Center(child: Text('Scan or select a product to start checkout'))
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: lines.length,
              itemBuilder: (context, i) {
                final line = lines[i];
                return Card(child: ListTile(
                  title: Text(line.product.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${money.format(line.product.unitPrice)} / ${line.product.unit}'),
                  trailing: SizedBox(width: 145, child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    IconButton(onPressed: () => _changeQty(i, -1), icon: const Icon(Icons.remove_circle_outline)),
                    Text(line.quantity.toStringAsFixed(line.product.isWeighted ? 3 : 0)),
                    IconButton(onPressed: () => _changeQty(i, 1), icon: const Icon(Icons.add_circle_outline)),
                  ])),
                ));
              },
            )),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Subtotal', style: TextStyle(color: Colors.black54)),
              Text(money.format(total)),
            ]),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total due', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text(money.format(total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.green)),
            ]),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, height: 52, child: FilledButton.icon(
              onPressed: lines.isEmpty ? null : () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PaymentScreenForCart(repository: widget.repository, lines: List.of(lines), total: total)),
              ).then((paid) { if (paid == true && mounted) setState(() => lines.clear()); }),
              icon: const Icon(Icons.payment),
              label: const Text('PAY & COMPLETE CHECKOUT', style: TextStyle(fontWeight: FontWeight.w800)),
            )),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: TextButton.icon(onPressed: lines.isEmpty ? null : () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hold order QR ticket is a planned next module.'))), icon: const Icon(Icons.pause_circle_outline), label: const Text('Hold order'))),
              Expanded(child: TextButton.icon(onPressed: () => setState(lines.clear), icon: const Icon(Icons.delete_outline), label: const Text('Clear cart'))),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class PaymentScreenForCart extends StatelessWidget {
  const PaymentScreenForCart({super.key, required this.repository, required this.lines, required this.total});
  final PosRepository repository;
  final List<CartLine> lines;
  final double total;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Complete payment')),
    body: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Amount due', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(NumberFormat.currency(symbol: r'$').format(total), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
        const SizedBox(height: 20),
        const Text('Choose a demo tender. Live card / QR processing requires a payment provider integration.'),
        const SizedBox(height: 16),
        for (final method in ['Cash', 'Card (demo)', 'QR (demo)'])
          Padding(padding: const EdgeInsets.only(bottom: 8), child: SizedBox(width: double.infinity, child: OutlinedButton(
            onPressed: () async {
              await repository.saveOrder(lines, total, method);
              if (context.mounted) Navigator.pop(context, true);
            },
            child: Text('Pay with $method'),
          ))),
      ]),
    )),
  );
}
