import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/theme/app_theme.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.repository});
  final Object repository;
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String method = 'Cash';
  double amount = 148.50;
  double paid = 50;
  bool whatsapp = true;
  bool sms = false;

  @override
  Widget build(BuildContext context) {
    final remaining = (amount - paid).clamp(0, amount);
    return Scaffold(
      appBar: AppBar(title: const Text('Split Payment & Receipt')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('TOTAL DUE', style: TextStyle(color: Colors.black54, fontWeight: FontWeight.bold)),
          Text('\$${amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
          Text('Paid: \$${paid.toStringAsFixed(2)}  ·  Remaining: \$${remaining.toStringAsFixed(2)}', style: const TextStyle(color: AppTheme.green)),
        ]))),
        const SizedBox(height: 12),
        const Text('PAYMENT METHODS', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: ['Cash', 'Card', 'QR'].map((m) => ChoiceChip(
          label: Text(m), selected: method == m, onSelected: (_) => setState(() => method = m),
        )).toList()),
        const SizedBox(height: 12),
        if (method == 'Cash') ...[
          const Text('QUICK CASH AMOUNTS'),
          Wrap(spacing: 8, children: [10, 20, 50, 100].map((v) => ActionChip(
            label: Text('\$$v'), onPressed: () => setState(() => paid = (paid + v).clamp(0, amount).toDouble()),
          )).toList()),
        ],
        if (method == 'QR') Center(child: Column(children: [
          QrImageView(data: 'FRESHMART-DEMO-${DateTime.now().millisecondsSinceEpoch}', size: 160),
          const Text('Demo QR only – not a payment request'),
        ])),
        if (method == 'Card') const Card(child: ListTile(
          leading: Icon(Icons.contactless, color: AppTheme.green),
          title: Text('Tap-to-Pay provider integration'),
          subtitle: Text('Requires an approved SoftPOS/payment SDK and merchant account.'),
        )),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('DIGITAL RECEIPT PREFERENCE', style: TextStyle(fontWeight: FontWeight.w800)),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: whatsapp, onChanged: (v) => setState(() => whatsapp = v), title: const Text('WhatsApp receipt')),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: sms, onChanged: (v) => setState(() => sms = v), title: const Text('SMS receipt')),
          const Text('Sending receipts requires a configured WhatsApp Business or SMS provider.', style: TextStyle(fontSize: 12, color: Colors.black54)),
        ]))),
        const SizedBox(height: 12),
        FilledButton(onPressed: remaining == 0 ? null : () => setState(() => paid = amount),
          child: Text('ADD $method TENDER')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => setState(() { paid = 0; method = 'Cash'; }),
          child: const Text('RESET DEMO PAYMENT')),
      ]),
    );
  }
}
