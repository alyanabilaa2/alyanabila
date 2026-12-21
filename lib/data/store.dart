import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// Lapisan penyimpanan lokal.
/// - Android/iOS : SQLite (sqflite) -> data relasional, bisa di-query offline.
/// - Web         : fallback ke SharedPreferences (JSON) agar app tetap jalan di browser.
abstract class LocalStore {
  Future<void> init();
  Future<List<Map<String, dynamic>>> all(String table, {String? orderBy});
  Future<int> insert(String table, Map<String, dynamic> row);
  Future<void> update(String table, int id, Map<String, dynamic> row);
  Future<void> delete(String table, int id);
  Future<void> deleteWhere(String table, String column, Object value);
  Future<void> clear(String table);

  /// Ganti seluruh isi tabel (dipakai saat sinkronisasi dari Supabase).
  Future<void> replaceAll(String table, List<Map<String, dynamic>> rows);

  static LocalStore create() => kIsWeb ? PrefsStore() : SqliteStore();
}

const _tables = ['products', 'favorites', 'cart', 'orders', 'notifications'];

class SqliteStore implements LocalStore {
  Database? _db;
  Database get db => _db!;

  @override
  Future<void> init() async {
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'atlete_trend.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE products(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            brand TEXT NOT NULL,
            category TEXT NOT NULL,
            price REAL NOT NULL,
            old_price REAL,
            description TEXT,
            rating REAL,
            reviews INTEGER,
            sizes TEXT,
            colors TEXT,
            color_name TEXT,
            images TEXT,
            stock INTEGER,
            trending INTEGER,
            created_at INTEGER
          )''');
        await db.execute('''
          CREATE TABLE favorites(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            product_id INTEGER NOT NULL,
            FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE
          )''');
        await db.execute('''
          CREATE TABLE cart(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            product_id INTEGER NOT NULL,
            size INTEGER,
            color INTEGER,
            color_name TEXT,
            qty INTEGER,
            FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE
          )''');
        await db.execute('''
          CREATE TABLE orders(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            code TEXT,
            items TEXT,
            subtotal REAL,
            shipping REAL,
            total REAL,
            name TEXT,
            phone TEXT,
            address TEXT,
            payment TEXT,
            status TEXT,
            created_at INTEGER
          )''');
        await db.execute('''
          CREATE TABLE notifications(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            body TEXT,
            created_at INTEGER,
            is_read INTEGER
          )''');
      },
    );
  }

  @override
  Future<List<Map<String, dynamic>>> all(String table, {String? orderBy}) async {
    final rows = await db.query(table, orderBy: orderBy ?? 'id ASC');
    return rows.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  Future<int> insert(String table, Map<String, dynamic> row) =>
      db.insert(table, row);

  @override
  Future<void> update(String table, int id, Map<String, dynamic> row) async {
    await db.update(table, row, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> delete(String table, int id) async {
    await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteWhere(String table, String column, Object value) async {
    await db.delete(table, where: '$column = ?', whereArgs: [value]);
  }

  @override
  Future<void> clear(String table) async {
    await db.delete(table);
  }

  @override
  Future<void> replaceAll(String table, List<Map<String, dynamic>> rows) async {
    await db.transaction((txn) async {
      await txn.delete(table);
      for (final r in rows) {
        await txn.insert(table, r,
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}

/// Penyimpanan berbasis SharedPreferences (dipakai di versi Web).
class PrefsStore implements LocalStore {
  late SharedPreferences _sp;
  final Map<String, List<Map<String, dynamic>>> _cache = {};

  @override
  Future<void> init() async {
    _sp = await SharedPreferences.getInstance();
    for (final t in _tables) {
      final raw = _sp.getString('tbl_$t');
      if (raw == null) {
        _cache[t] = [];
      } else {
        try {
          _cache[t] = (jsonDecode(raw) as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        } catch (_) {
          _cache[t] = [];
        }
      }
    }
  }

  Future<void> _save(String t) async {
    await _sp.setString('tbl_$t', jsonEncode(_cache[t]));
  }

  @override
  Future<List<Map<String, dynamic>>> all(String table, {String? orderBy}) async {
    return (_cache[table] ?? []).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  Future<int> insert(String table, Map<String, dynamic> row) async {
    final key = 'seq_$table';
    final next = (_sp.getInt(key) ?? 0) + 1;
    await _sp.setInt(key, next);
    final r = Map<String, dynamic>.from(row)..['id'] = next;
    (_cache[table] ??= []).add(r);
    await _save(table);
    return next;
  }

  @override
  Future<void> update(String table, int id, Map<String, dynamic> row) async {
    final list = _cache[table] ?? [];
    final i = list.indexWhere((e) => e['id'] == id);
    if (i >= 0) {
      list[i] = {...list[i], ...row, 'id': id};
      await _save(table);
    }
  }

  @override
  Future<void> delete(String table, int id) async {
    _cache[table]?.removeWhere((e) => e['id'] == id);
    await _save(table);
  }

  @override
  Future<void> deleteWhere(String table, String column, Object value) async {
    _cache[table]?.removeWhere((e) => e[column] == value);
    await _save(table);
  }

  @override
  Future<void> clear(String table) async {
    _cache[table] = [];
    await _save(table);
  }

  @override
  Future<void> replaceAll(String table, List<Map<String, dynamic>> rows) async {
    _cache[table] = rows.map((e) => Map<String, dynamic>.from(e)).toList();
    int maxId = _sp.getInt('seq_$table') ?? 0;
    for (final r in rows) {
      final id = (r['id'] as num?)?.toInt() ?? 0;
      if (id > maxId) maxId = id;
    }
    await _sp.setInt('seq_$table', maxId);
    await _save(table);
  }
}
