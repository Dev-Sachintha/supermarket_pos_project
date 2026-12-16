
class Product {
  const Product({
    required this.id,
    required this.barcode,
    required this.name,
    required this.category,
    this.categoryId,
    required this.unitPrice,
    this.unit = 'each',
    this.isWeighted = false,
    this.pluCode,
    this.stockQty = 0,
  });

  final String id;
  final String barcode;
  final String name;
  final String category;
  final String? categoryId;
  final double unitPrice;
  final String unit;
  final bool isWeighted;
  final String? pluCode;
  final double stockQty;

  Map<String, Object?> toMap() => {
        'id': id,
        'barcode': barcode,
        'name': name,
        'category': category,
        'category_id': categoryId,
        'unit_price': unitPrice,
        'unit': unit,
        'is_weighted': isWeighted ? 1 : 0,
        'plu_code': pluCode,
        'stock_qty': stockQty,
      };

  factory Product.fromMap(Map<String, Object?> map) => Product(
        id: map['id'] as String,
        barcode: (map['barcode'] as String?) ?? '',
        name: map['name'] as String,
        category: map['category'] as String,
        categoryId: map['category_id'] as String?,
        unitPrice: (map['unit_price'] as num).toDouble(),
        unit: (map['unit'] as String?) ?? 'each',
        isWeighted: (map['is_weighted'] as int? ?? 0) == 1,
        pluCode: map['plu_code'] as String?,
        stockQty: (map['stock_qty'] as num? ?? 0).toDouble(),
      );
}
