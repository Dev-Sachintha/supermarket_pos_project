import 'product.dart';

class CartLine {
  const CartLine({required this.product, required this.quantity});
  final Product product;
  final double quantity;
  double get total => product.unitPrice * quantity;
}
