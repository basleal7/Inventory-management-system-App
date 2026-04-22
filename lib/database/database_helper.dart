import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('inventory.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        productId INTEGER NOT NULL,
        productName TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        totalPrice REAL NOT NULL,
        saleDate TEXT NOT NULL,
        FOREIGN KEY (productId) REFERENCES products (id) ON DELETE CASCADE
      )
    ''');
  }

  // Product CRUD Operations
  Future<int> insertProduct(Product product) async {
    final db = await database;
    return await db.insert('products', product.toMap());
  }

  Future<List<Product>> getAllProducts() async {
    final db = await database;
    final result = await db.query('products', orderBy: 'name ASC');
    return result.map((map) => Product.fromMap(map)).toList();
  }

  Future<List<Product>> searchProducts(String query) async {
    final db = await database;
    final result = await db.query(
      'products',
      where: 'name LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'name ASC',
    );
    return result.map((map) => Product.fromMap(map)).toList();
  }

  Future<Product?> getProduct(int id) async {
    final db = await database;
    final result = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return Product.fromMap(result.first);
    }
    return null;
  }

  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getTotalProducts() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM products');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getTotalStock() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT SUM(quantity) as total FROM products',
    );
    final total = result.first['total'];
    return total != null ? total as int : 0;
  }

  // Sale CRUD Operations
  Future<int> insertSale(Sale sale) async {
    final db = await database;
    return await db.insert('sales', sale.toMap());
  }

  Future<List<Sale>> getAllSales() async {
    final db = await database;
    final result = await db.query('sales', orderBy: 'saleDate DESC');
    return result.map((map) => Sale.fromMap(map)).toList();
  }

  Future<List<Sale>> getSalesByDateRange(DateTime start, DateTime end) async {
    final db = await database;
    final result = await db.query(
      'sales',
      where: 'saleDate BETWEEN ? AND ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'saleDate DESC',
    );
    return result.map((map) => Sale.fromMap(map)).toList();
  }

  Future<List<Sale>> getSalesByDate(DateTime date) async {
    final db = await database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getSalesByDateRange(startOfDay, endOfDay);
  }

  Future<double> getTotalSalesAmount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT SUM(totalPrice) as total FROM sales',
    );
    final total = result.first['total'];
    return total != null ? total as double : 0.0;
  }

  Future<double> getTotalSalesAmountByDate(DateTime date) async {
    final db = await database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final result = await db.rawQuery(
      'SELECT SUM(totalPrice) as total FROM sales WHERE saleDate BETWEEN ? AND ?',
      [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
    );
    final total = result.first['total'];
    return total != null ? total as double : 0.0;
  }

  Future<int> getTotalSalesCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM sales');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // Transaction for sale with stock update
  Future<bool> processSale(
    int productId,
    int quantity,
    double totalPrice,
  ) async {
    final db = await database;
    try {
      await db.transaction((txn) async {
        // Get product
        final productResult = await txn.query(
          'products',
          where: 'id = ?',
          whereArgs: [productId],
        );

        if (productResult.isEmpty) {
          throw Exception('Product not found');
        }

        final product = Product.fromMap(productResult.first);

        // Check stock
        if (product.quantity < quantity) {
          throw Exception('Insufficient stock');
        }

        // Update product quantity
        await txn.update(
          'products',
          {'quantity': product.quantity - quantity},
          where: 'id = ?',
          whereArgs: [productId],
        );

        // Insert sale
        final sale = Sale(
          productId: productId,
          productName: product.name,
          quantity: quantity,
          totalPrice: totalPrice,
          saleDate: DateTime.now(),
        );

        await txn.insert('sales', sale.toMap());
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // Reset database
  Future<void> resetDatabase() async {
    final db = await database;
    await db.delete('sales');
    await db.delete('products');
  }

  Future close() async {
    final db = await database;
    db.close();
  }
}
