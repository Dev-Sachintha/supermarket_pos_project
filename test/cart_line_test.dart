import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_pos/models/product.dart';
import 'package:supermarket_pos/models/cart_line.dart';

void main() {
  test('cart line total multiplies price by quantity', () {
    const product = Product(
      id: 'T1', barcode: '123', name: 'Test item',
      category: 'Test', unitPrice: 2.50,
    );
    const line = CartLine(product: product, quantity: 3);
    expect(line.total, 7.50);
  });
}
