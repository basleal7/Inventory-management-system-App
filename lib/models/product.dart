class Product {
  final int? id;
  final String name;
  final String category;
  final double price;
  int quantity;

  Product({
    this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.quantity,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'price': price,
      'quantity': quantity,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      category: map['category'] as String,
      price: map['price'] as double,
      quantity: map['quantity'] as int,
    );
  }

  Product copyWith({
    int? id,
    String? name,
    String? category,
    double? price,
    int? quantity,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
    );
  }
}
