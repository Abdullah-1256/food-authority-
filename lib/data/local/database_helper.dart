import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static const String databaseName = 'offline_sync.db';
  static const int databaseVersion = 2; // Increment version for new table
  static const String tableForms = 'forms';
  static const String tableAuditSubmissions = 'audit_submissions';

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, databaseName);

    final db = await openDatabase(
      path,
      version: databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    // Ensure audit_submissions table exists (for migration robustness)
    await _ensureAuditTableExists(db);

    return db;
  }

  Future<void> _ensureAuditTableExists(Database db) async {
    try {
      // Check if table exists
      final result = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='$tableAuditSubmissions'",
      );

      if (result.isEmpty) {
        // Create the table if it doesn't exist
        await db.execute('''
          CREATE TABLE $tableAuditSubmissions (
            id TEXT PRIMARY KEY,
            scheme_id TEXT,
            scheme_name TEXT NOT NULL,
            location_name TEXT,
            latitude REAL,
            longitude REAL,
            field_values TEXT NOT NULL, -- JSON string
            images TEXT NOT NULL, -- JSON string
            status TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            submitted_at INTEGER,
            reviewed_at INTEGER,
            reviewed_by TEXT,
            notes TEXT,
            user_id TEXT,
            sync_status TEXT NOT NULL DEFAULT 'pending'
          )
        ''');
        debugPrint('Created audit_submissions table');
      }
    } catch (e) {
      debugPrint('Error ensuring audit table exists: $e');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableForms (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        file_path TEXT,
        sync_status TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    // Create audit_submissions table
    await db.execute('''
      CREATE TABLE $tableAuditSubmissions (
        id TEXT PRIMARY KEY,
        scheme_id TEXT,
        scheme_name TEXT NOT NULL,
        location_name TEXT,
        latitude REAL,
        longitude REAL,
        field_values TEXT NOT NULL, -- JSON string
        images TEXT NOT NULL, -- JSON string
        status TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        submitted_at INTEGER,
        reviewed_at INTEGER,
        reviewed_by TEXT,
        notes TEXT,
        user_id TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add audit_submissions table for version 2
      await db.execute('''
        CREATE TABLE $tableAuditSubmissions (
          id TEXT PRIMARY KEY,
          scheme_id TEXT,
          scheme_name TEXT NOT NULL,
          location_name TEXT,
          latitude REAL,
          longitude REAL,
          field_values TEXT NOT NULL, -- JSON string
          images TEXT NOT NULL, -- JSON string
          status TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          submitted_at INTEGER,
          reviewed_at INTEGER,
          reviewed_by TEXT,
          notes TEXT,
          user_id TEXT,
          sync_status TEXT NOT NULL DEFAULT 'pending'
        )
      ''');
    }
  }

  // Debug method to check if audit submissions table exists
  Future<bool> auditTableExists() async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='$tableAuditSubmissions'",
    );
    return result.isNotEmpty;
  }

  // Debug method to get audit count
  Future<int> getAuditCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $tableAuditSubmissions',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // Debug method to get unsynced audit count
  Future<int> getUnsyncedAuditCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $tableAuditSubmissions WHERE sync_status IN (?, ?)',
      ['pending', 'failed'],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> insertOrUpdateForm(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert(
      tableForms,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getForms() async {
    final db = await database;
    return await db.query(tableForms, orderBy: 'created_at DESC');
  }

  Future<List<Map<String, dynamic>>> getUnsyncedForms() async {
    final db = await database;
    return await db.query(
      tableForms,
      where: 'sync_status = ? OR sync_status = ?',
      whereArgs: ['pending', 'failed'],
    );
  }

  Future<void> updateFormSyncStatus(String id, String status) async {
    final db = await database;
    await db.update(
      tableForms,
      {'sync_status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteForm(String id) async {
    final db = await database;
    await db.delete(tableForms, where: 'id = ?', whereArgs: [id]);
  }

  // Audit Submissions methods
  Future<void> insertOrUpdateAuditSubmission(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert(
      tableAuditSubmissions,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getAuditSubmissions() async {
    final db = await database;
    return await db.query(tableAuditSubmissions, orderBy: 'created_at DESC');
  }

  Future<List<Map<String, dynamic>>> getUnsyncedAuditSubmissions() async {
    final db = await database;
    return await db.query(
      tableAuditSubmissions,
      where: 'sync_status = ? OR sync_status = ?',
      whereArgs: ['pending', 'failed'],
    );
  }

  Future<void> updateAuditSubmissionSyncStatus(String id, String status) async {
    final db = await database;
    await db.update(
      tableAuditSubmissions,
      {'sync_status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteAuditSubmission(String id) async {
    final db = await database;
    await db.delete(tableAuditSubmissions, where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, dynamic>?> getAuditSubmission(String id) async {
    final db = await database;
    final results = await db.query(
      tableAuditSubmissions,
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }
}
