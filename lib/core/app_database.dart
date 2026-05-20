import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const _dbName = 'identimate.db';
  static const _dbVersion = 4;

  static const String _createUsersTableSql = '''
    CREATE TABLE IF NOT EXISTS users (
      npm TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      password TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''';

  static const String _createPostsTableSql = '''
    CREATE TABLE IF NOT EXISTS posts (
      id TEXT PRIMARY KEY,
      user_npm TEXT NOT NULL,
      author_name TEXT NOT NULL,
      author_npm TEXT NOT NULL,
      photo_path TEXT NOT NULL,
      caption TEXT NOT NULL,
      created_at TEXT NOT NULL
    )
  ''';

  static const String _createSessionsTableSql = '''
    CREATE TABLE IF NOT EXISTS sessions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_npm TEXT NOT NULL,
      user_name TEXT NOT NULL,
      role TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1,
      last_login_at TEXT NOT NULL
    )
  ''';

  static const String _createEventsTableSql = '''
    CREATE TABLE IF NOT EXISTS events (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      start_time TEXT NOT NULL,
      end_time TEXT NOT NULL,
      lat REAL NOT NULL,
      lng REAL NOT NULL,
      radius REAL NOT NULL,
      creator TEXT NOT NULL,
      features_json TEXT NOT NULL,
      created_at TEXT NOT NULL
    )
  ''';

  static const String _createAttendanceRecordsTableSql = '''
    CREATE TABLE IF NOT EXISTS attendance_records (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      event_id TEXT NOT NULL,
      event_name TEXT NOT NULL,
      status TEXT NOT NULL,
      nim TEXT NOT NULL,
      name TEXT NOT NULL,
      time TEXT NOT NULL,
      location TEXT NOT NULL,
      distance_meter TEXT NOT NULL,
      proof_path TEXT NOT NULL,
      reason TEXT NOT NULL,
      event_window TEXT NOT NULL,
      latitude REAL,
      longitude REAL,
      submitted_at TEXT
    )
  ''';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    await _ensureSchema(_db!);
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await _ensureSchema(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await _ensureSchema(db);
  }

  Future<void> _ensureSchema(Database db) async {
    await db.execute(_createUsersTableSql);
    await db.execute(_createEventsTableSql);
    await db.execute(_createAttendanceRecordsTableSql);
    await db.execute(_createPostsTableSql);
    await db.execute(_createSessionsTableSql);
    await _ensureAttendanceColumns(db);
  }

  Future<void> _ensureAttendanceColumns(Database db) async {
    final tableInfo = await db.rawQuery('PRAGMA table_info(attendance_records)');
    final columnNames = tableInfo
        .map((row) => row['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet();

    if (!columnNames.contains('latitude')) {
      await db.execute('ALTER TABLE attendance_records ADD COLUMN latitude REAL');
    }
    if (!columnNames.contains('longitude')) {
      await db.execute('ALTER TABLE attendance_records ADD COLUMN longitude REAL');
    }
    if (!columnNames.contains('submitted_at')) {
      await db.execute('ALTER TABLE attendance_records ADD COLUMN submitted_at TEXT');
    }
  }

  Future<void> upsertUser({
    required String npm,
    required String name,
    required String password,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.insert(
      'users',
      {
        'npm': npm,
        'name': name,
        'password': password,
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> findUserByNpm(String npm) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'npm = ?',
      whereArgs: [npm],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<Map<String, dynamic>?> authenticateUser({
    required String npm,
    required String password,
  }) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'npm = ? AND password = ?',
      whereArgs: [npm, password],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<void> updateUserProfile({
    required String currentNpm,
    required String newNpm,
    required String newName,
  }) async {
    final db = await database;
    final existingRows = await db.query(
      'users',
      where: 'npm = ?',
      whereArgs: [currentNpm],
      limit: 1,
    );

    if (existingRows.isEmpty) return;

    await db.transaction((txn) async {
      await txn.update(
        'users',
        {
          'npm': newNpm,
          'name': newName,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'npm = ?',
        whereArgs: [currentNpm],
      );

      await txn.update(
        'posts',
        {
          'user_npm': newNpm,
          'author_name': newName,
          'author_npm': newNpm,
        },
        where: 'user_npm = ?',
        whereArgs: [currentNpm],
      );

      await txn.update(
        'attendance_records',
        {
          'nim': newNpm,
          'name': newName,
        },
        where: 'nim = ?',
        whereArgs: [currentNpm],
      );

      await txn.update(
        'sessions',
        {
          'user_npm': newNpm,
          'user_name': newName,
        },
        where: 'user_npm = ?',
        whereArgs: [currentNpm],
      );
    });
  }

  Future<void> upsertPost(Map<String, Object?> post) async {
    final db = await database;
    await db.insert(
      'posts',
      post,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> fetchPostsByUser(
    String userNpm, {
    int? limit,
  }) async {
    final db = await database;
    return db.query(
      'posts',
      where: 'user_npm = ?',
      whereArgs: [userNpm],
      orderBy: 'created_at DESC',
      limit: limit,
    );
  }

  Future<Map<String, dynamic>?> findPostById(String id) async {
    final db = await database;
    final rows = await db.query(
      'posts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<int> countPostsByUser(String userNpm) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM posts WHERE user_npm = ?',
      [userNpm],
    );
    final total = result.first['total'];
    if (total is int) return total;
    if (total is num) return total.toInt();
    return 0;
  }

  Future<void> createSession({
    required String userNpm,
    required String userName,
    required String role,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.update('sessions', {'is_active': 0});
      await txn.insert('sessions', {
        'user_npm': userNpm,
        'user_name': userName,
        'role': role,
        'is_active': 1,
        'last_login_at': now,
      });
    });
  }

  Future<Map<String, dynamic>?> fetchActiveSession() async {
    final db = await database;
    final rows = await db.query(
      'sessions',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'last_login_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<void> clearActiveSessions() async {
    final db = await database;
    await db.update(
      'sessions',
      {'is_active': 0},
      where: 'is_active = ?',
      whereArgs: [1],
    );
  }

  Future<void> upsertEvent({
    required String id,
    required String name,
    required String startTime,
    required String endTime,
    required double lat,
    required double lng,
    required double radius,
    required String creator,
    required String featuresJson,
    String? createdAt,
  }) async {
    final db = await database;
    await db.insert(
      'events',
      {
        'id': id,
        'name': name,
        'start_time': startTime,
        'end_time': endTime,
        'lat': lat,
        'lng': lng,
        'radius': radius,
        'creator': creator,
        'features_json': featuresJson,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> fetchEvents() async {
    final db = await database;
    return db.query('events', orderBy: 'start_time ASC');
  }

  Future<Map<String, dynamic>?> findEventById(String id) async {
    final db = await database;
    final rows = await db.query(
      'events',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<void> deleteEventById(String id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('events', where: 'id = ?', whereArgs: [id]);
      await txn.delete('attendance_records', where: 'event_id = ?', whereArgs: [id]);
    });
  }

  Future<void> insertAttendanceRecord({
    required String eventId,
    required String eventName,
    required String status,
    required String nim,
    required String name,
    required String time,
    required String location,
    required String distanceMeter,
    required String proofPath,
    required String reason,
    required String eventWindow,
    double? latitude,
    double? longitude,
    String? submittedAt,
  }) async {
    final db = await database;
    await db.insert(
      'attendance_records',
      {
        'event_id': eventId,
        'event_name': eventName,
        'status': status,
        'nim': nim,
        'name': name,
        'time': time,
        'location': location,
        'distance_meter': distanceMeter,
        'proof_path': proofPath,
        'reason': reason,
        'event_window': eventWindow,
        'latitude': latitude,
        'longitude': longitude,
        'submitted_at': submittedAt ?? time,
      },
    );
  }

  Future<Map<String, dynamic>?> findAttendanceByEventAndNim({
    required String eventId,
    required String nim,
  }) async {
    final db = await database;
    final rows = await db.query(
      'attendance_records',
      where: 'event_id = ? AND nim = ?',
      whereArgs: [eventId, nim],
      orderBy: 'COALESCE(submitted_at, time) DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<List<Map<String, dynamic>>> fetchAttendanceByNim(String nim) async {
    final db = await database;
    return db.rawQuery(
      '''
      SELECT *
      FROM attendance_records
      WHERE nim = ?
      ORDER BY COALESCE(submitted_at, time) DESC, id DESC
      ''',
      [nim],
    );
  }

  Future<int> countAttendanceByNim(String nim) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM attendance_records WHERE nim = ?',
      [nim],
    );
    final total = result.first['total'];
    if (total is int) return total;
    if (total is num) return total.toInt();
    return 0;
  }
}
