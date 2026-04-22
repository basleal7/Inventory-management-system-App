class Sale {
  final int? id;
  final int productId;
  final String productName;
  final int quantity;
  final double totalPrice;
  final DateTime saleDate;

  Sale({
    this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.totalPrice,
    required this.saleDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
      'totalPrice': totalPrice,
      'saleDate': saleDate.toIso8601String(),
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'] as int?,
      productId: map['productId'] as int,
      productName: map['productName'] as String,
      quantity: map['quantity'] as int,
      totalPrice: map['totalPrice'] as double,
      saleDate: DateTime.parse(map['saleDate'] as String),
    );
  }
}
