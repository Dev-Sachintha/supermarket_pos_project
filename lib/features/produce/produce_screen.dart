import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/pos_repository.dart';

class ProduceScreen extends StatefulWidget {
  const ProduceScreen({super.key, required this.repository});
  final PosRepository repository;
  @override
  State<ProduceScreen> createState() => _ProduceScreenState();
}

class _ProduceScreenState extends State<ProduceScreen> {
  double weight = 1.425;
  String category = 'Fruits';
  String selected = 'Organic Bananas';
  final items = const {
    'Fruits': ['Bananas', 'Fuji Apples', 'Oranges', 'Green Kiwi', 'Avocados', 'Lemon'],
    'Vegetables': ['Tomatoes', 'Carrots', 'Potatoes', 'Cucumber'],
    'Bakery': ['Sourdough Bread', 'Croissant'],
    'Deli': ['Cheddar', 'Chicken Slices'],
  };
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fresh Produce & PLU')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [Icon(Icons.bluetooth_connected, color: AppTheme.green), SizedBox(width: 8), Text('SCALE CONNECTED · DEMO', style: TextStyle(color: AppTheme.green, fontWeight: FontWeight.bold, fontSize: 12))]),
            const SizedBox(height: 18),
            Text(weight.toStringAsFixed(3), style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w900)),
            const Text('kg  ·  simulated live weight', style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: () => setState(() => weight = 0), icon: const Icon(Icons.restart_alt), label: const Text('TARE / ZERO'))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton.icon(onPressed: () => setState(() => weight = 1.425), icon: const Icon(Icons.scale), label: const Text('DEMO WEIGHT'))),
            ]),
          ],
        ))),
        const SizedBox(height: 14),
        Wrap(spacing: 8, children: items.keys.map((key) => ChoiceChip(
          label: Text(key), selected: category == key,
          onSelected: (_) => setState(() { category = key; selected = items[key]!.first; }),
        )).toList()),
        const SizedBox(height: 14),
        Text('QUICK PLU GRID · $category', style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 2.2, crossAxisSpacing: 8, mainAxisSpacing: 8,
          children: items[category]!.map((name) => Card(
            color: selected == name ? const Color(0xFFE3F6EC) : Colors.white,
            child: InkWell(onTap: () => setState(() => selected = name),
              child: Center(child: Text(name, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
            ),
          )).toList(),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$selected · ${weight.toStringAsFixed(3)} kg selected. Connect a compatible scale to use real weight.')),
        ), icon: const Icon(Icons.add_shopping_cart), label: const Text('ADD WEIGHED ITEM TO CART')),
        const SizedBox(height: 8),
        const Text('Hardware note: this screen currently uses simulated weight. The Bluetooth adapter must be implemented for the exact scale model and protocol.', style: TextStyle(color: Colors.black54, fontSize: 12)),
      ]),
    );
  }
}
