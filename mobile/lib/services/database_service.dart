import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'creditbridge.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Users table (local auth)
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        national_id TEXT UNIQUE NOT NULL,
        phone_number TEXT UNIQUE NOT NULL,
        date_of_birth TEXT NOT NULL,
        province TEXT NOT NULL,
        district TEXT NOT NULL,
        occupation_category TEXT NOT NULL,
        primary_mobile_money_platform TEXT NOT NULL,
        years_using_mobile_money TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        biometric_enabled INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        last_login_at TEXT
      )
    ''');

    // Transactions table
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        transaction_type TEXT NOT NULL,
        amount REAL NOT NULL,
        currency TEXT DEFAULT 'USD',
        mobile_money_platform TEXT NOT NULL,
        transaction_date TEXT NOT NULL,
        balance_after REAL,
        recipient_number TEXT,
        sender_number TEXT,
        reference_number TEXT,
        description TEXT,
        category TEXT,
        source TEXT DEFAULT 'manual',
        status TEXT DEFAULT 'verified',
        created_at TEXT NOT NULL,
        verified_at TEXT,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    // Create index for faster transaction queries
    await db.execute('''
      CREATE INDEX idx_transactions_user_id ON transactions(user_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_transactions_date ON transactions(transaction_date)
    ''');

    // CreditScores table
    await db.execute('''
      CREATE TABLE credit_scores (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        score INTEGER NOT NULL,
        score_category TEXT NOT NULL,
        calculation_method TEXT NOT NULL,
        factors_considered TEXT,
        transaction_count INTEGER,
        average_transaction_value REAL,
        transaction_frequency_score REAL,
        balance_consistency_score REAL,
        mobile_money_tenure_score REAL,
        calculated_at TEXT NOT NULL,
        valid_until TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    // Create index for credit scores
    await db.execute('''
      CREATE INDEX idx_credit_scores_user_id ON credit_scores(user_id)
    ''');

    // Consents table
    await db.execute('''
      CREATE TABLE consents (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        consent_type TEXT NOT NULL,
        consent_text TEXT NOT NULL,
        granted INTEGER NOT NULL,
        granted_at TEXT,
        revoked_at TEXT,
        ip_address TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    // Create index for consents
    await db.execute('''
      CREATE INDEX idx_consents_user_id ON consents(user_id)
    ''');

    // AuditLogs table
    await db.execute('''
      CREATE TABLE audit_logs (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        action TEXT NOT NULL,
        entity_type TEXT,
        entity_id TEXT,
        old_values TEXT,
        new_values TEXT,
        ip_address TEXT,
        user_agent TEXT,
        status TEXT,
        error_message TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL
      )
    ''');

    // Create index for audit logs
    await db.execute('''
      CREATE INDEX idx_audit_logs_user_id ON audit_logs(user_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at)
    ''');

    // MobileMoneyProviders table
    await db.execute('''
      CREATE TABLE mobile_money_providers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        code TEXT UNIQUE NOT NULL,
        country TEXT DEFAULT 'Zimbabwe',
        sms_pattern TEXT,
        transaction_code_pattern TEXT,
        is_active INTEGER DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Insert default mobile money providers for Zimbabwe
    await _insertDefaultMobileMoneyProviders(db);
  }

  Future<void> _insertDefaultMobileMoneyProviders(Database db) async {
    final now = DateTime.now().toIso8601String();

    final providers = [
      {
        'id': 'ecocash',
        'name': 'EcoCash',
        'code': 'ECOCASH',
        'country': 'Zimbabwe',
        'sms_pattern': 'EcoCash',
        'transaction_code_pattern': null,
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'onemoney',
        'name': 'OneMoney',
        'code': 'ONEMONEY',
        'country': 'Zimbabwe',
        'sms_pattern': 'OneMoney',
        'transaction_code_pattern': null,
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'innbucks',
        'name': 'InnBucks',
        'code': 'INNBUCKS',
        'country': 'Zimbabwe',
        'sms_pattern': 'InnBucks',
        'transaction_code_pattern': null,
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
    ];

    for (var provider in providers) {
      await db.insert('mobile_money_providers', provider);
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database migrations here when schema changes
    if (oldVersion < 2) {
      // Add status and verified_at columns to transactions table
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN status TEXT DEFAULT "verified"',
      );
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN verified_at TEXT',
      );
    }
  }

  // Generic query methods
  Future<List<Map<String, dynamic>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    return await db.query(
      table,
      distinct: distinct,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  Future<int> insert(String table, Map<String, dynamic> values) async {
    final db = await database;
    return await db.insert(table, values);
  }

  Future<int> update(
    String table,
    Map<String, dynamic> values, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    return await db.update(
      table,
      values,
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    return await db.delete(
      table,
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<List<Map<String, dynamic>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    final db = await database;
    return await db.rawQuery(sql, arguments);
  }

  Future<int> rawInsert(String sql, [List<Object?>? arguments]) async {
    final db = await database;
    return await db.rawInsert(sql, arguments);
  }

  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) async {
    final db = await database;
    return await db.rawUpdate(sql, arguments);
  }

  Future<int> rawDelete(String sql, [List<Object?>? arguments]) async {
    final db = await database;
    return await db.rawDelete(sql, arguments);
  }

  // Transaction support
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return await db.transaction(action);
  }

  // Close database
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }

  // Delete database (useful for testing)
  Future<void> deleteDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'creditbridge.db');
    await databaseFactory.deleteDatabase(path);
    _database = null;
  }
}
