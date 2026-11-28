import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _database;

  DatabaseHelper._();

  Future<Database> get database async {
    _database ??= await initializeDatabase();
    return _database!;
  }

  // Initialize the local SQLite database.
  Future<Database> initializeDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'chicken_republic.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: createTables,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  // Create tables and populate the initial menu.
  Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE foods (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price INTEGER NOT NULL CHECK(price > 0)
      )
    ''');

    await db.execute('''
      CREATE TABLE order_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        budget INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        food_name TEXT NOT NULL,
        price INTEGER NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (order_id) REFERENCES order_plans(id)
          ON DELETE CASCADE
      )
    ''');

    final menu = [
      {'name': 'Jollof Rice', 'price': 1500},
      {'name': 'Fried Rice', 'price': 1500},
      {'name': 'White Rice', 'price': 1200},
      {'name': 'Fried Chicken', 'price': 2500},
      {'name': 'Grilled Chicken', 'price': 2800},
      {'name': 'Spicy Chicken', 'price': 2700},
      {'name': 'Chicken Burger', 'price': 3000},
      {'name': 'Chicken Wrap', 'price': 2800},
      {'name': 'Chicken Pie', 'price': 1000},
      {'name': 'Meat Pie', 'price': 1000},
      {'name': 'French Fries', 'price': 1500},
      {'name': 'Fried Plantain', 'price': 1000},
      {'name': 'Coleslaw', 'price': 800},
      {'name': 'Moi Moi', 'price': 800},
      {'name': 'Chicken Nuggets', 'price': 2000},
      {'name': 'Chicken Wings', 'price': 2500},
      {'name': 'Spaghetti', 'price': 1800},
      {'name': 'Chocolate Muffin', 'price': 1200},
      {'name': 'Soft Drink', 'price': 500},
      {'name': 'Bottled Water', 'price': 300},
    ];

    final batch = db.batch();

    for (final food in menu) {
      batch.insert('foods', food);
    }

    await batch.commit(noResult: true);
  }

  // Retrieve all menu items.
  Future<List<Map<String, dynamic>>> getFoods() async {
    final db = await database;
    return db.query('foods', orderBy: 'id ASC');
  }

  // Add a new food item.
  Future<int> addFood(String name, int price) async {
    final db = await database;

    return db.insert('foods', {
      'name': name,
      'price': price,
    });
  }

  // Update an existing food item.
  Future<int> updateFood(int id, String name, int price) async {
    final db = await database;

    return db.update(
      'foods',
      {'name': name, 'price': price},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Delete a food item.
  Future<int> deleteFood(int id) async {
    final db = await database;

    return db.delete(
      'foods',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Save a meal plan and its items together.
  Future<int> saveOrderPlan(
    String date,
    int budget,
    List<Map<String, dynamic>> items,
  ) async {
    final db = await database;

    return db.transaction((txn) async {
      final orderId = await txn.insert('order_plans', {
        'date': date,
        'budget': budget,
      });

      for (final item in items) {
        await txn.insert('order_items', {
          'order_id': orderId,
          'food_name': item['food_name'],
          'price': item['price'],
          'quantity': item['quantity'],
        });
      }

      return orderId;
    });
  }

  // Retrieve meal plans in descending date order.
  Future<List<Map<String, dynamic>>> getOrderPlans() async {
    final db = await database;

    return db.query(
      'order_plans',
      orderBy: 'date DESC, id DESC',
    );
  }

  // Retrieve meal plans matching a selected date.
  Future<List<Map<String, dynamic>>> getPlansByDate(
    String date,
  ) async {
    final db = await database;

    return db.query(
      'order_plans',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'id DESC',
    );
  }

  // Retrieve the items belonging to a meal plan.
  Future<List<Map<String, dynamic>>> getOrderItems(
    int orderId,
  ) async {
    final db = await database;

    return db.query(
      'order_items',
      where: 'order_id = ?',
      whereArgs: [orderId],
      orderBy: 'id ASC',
    );
  }
}