import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../../domain/models/finance_models.dart';
import '../../domain/models/local_rule.dart';

abstract interface class CacheStore {
  Future<void> saveRulesPack(String countryCode, List<LocalRule> rules);
  Future<List<LocalRule>> getRulesForCountry(String countryCode);
  Future<List<String>> getCachedCountryCodes();
  Future<void> saveRate(LiveCurrencyRate rate);
  Future<LiveCurrencyRate?> getRate(String base, String target);
  Future<void> saveExpense(String tripId, TravelExpense expense);
  Future<void> deleteExpense(String expenseId);
  Future<List<TravelExpense>> getExpenses(String tripId);
  Future<void> toggleSavedStay(String stayId);
  Future<Set<String>> getSavedStayIds();
  Future<void> close();
}

/// Fast synchronous-backed store useful inside FakeAsync widget tests where
/// spawning a sqflite background isolate would block test timers.
class InMemoryCacheStore implements CacheStore {
  final Map<String, List<LocalRule>> _rules = {};
  final Map<String, LiveCurrencyRate> _rates = {};
  final Map<String, List<TravelExpense>> _expenses = {};
  final Set<String> _savedStays = {};

  @override
  Future<void> saveRulesPack(String countryCode, List<LocalRule> rules) async {
    _rules[countryCode.toUpperCase()] = List.of(rules);
  }

  @override
  Future<List<LocalRule>> getRulesForCountry(String countryCode) async {
    return List.of(_rules[countryCode.toUpperCase()] ?? const []);
  }

  @override
  Future<List<String>> getCachedCountryCodes() async => _rules.keys.toList();

  @override
  Future<void> saveRate(LiveCurrencyRate rate) async {
    _rates['${rate.base}_${rate.target}'] = rate;
  }

  @override
  Future<LiveCurrencyRate?> getRate(String base, String target) async {
    final found = _rates['${base.toUpperCase()}_${target.toUpperCase()}'];
    if (found == null) return null;
    return LiveCurrencyRate(
      base: found.base,
      target: found.target,
      rate: found.rate,
      provider: found.provider,
      fetchedAt: found.fetchedAt,
      isCached: true,
      isStaleFallback: found.isStaleFallback,
    );
  }

  @override
  Future<void> saveExpense(String tripId, TravelExpense expense) async {
    final list = _expenses.putIfAbsent(tripId, () => []);
    list.removeWhere((e) => e.id == expense.id);
    list.insert(0, expense);
  }

  @override
  Future<void> deleteExpense(String expenseId) async {
    for (final list in _expenses.values) {
      list.removeWhere((e) => e.id == expenseId);
    }
  }

  @override
  Future<List<TravelExpense>> getExpenses(String tripId) async {
    return List.of(_expenses[tripId] ?? const []);
  }

  @override
  Future<void> toggleSavedStay(String stayId) async {
    if (_savedStays.contains(stayId)) {
      _savedStays.remove(stayId);
    } else {
      _savedStays.add(stayId);
    }
  }

  @override
  Future<Set<String>> getSavedStayIds() async => Set.of(_savedStays);

  @override
  Future<void> close() async {}
}

/// Persistent SQLite offline cache for unwritten local rules, FX rates,
/// offline expenses queue, and saved stays.
class OfflineCacheDb implements CacheStore {
  OfflineCacheDb({this._factory, this._customPath});

  final DatabaseFactory? _factory;
  final String? _customPath;
  Database? _db;

  Future<Database> _open() async {
    if (_db != null) return _db!;

    final dbPath = _customPath ?? p.join(await getDatabasesPath(), 'nitikara_cache.db');
    final openFn = _factory != null
        ? (String path, {required int version, required OnDatabaseCreateFn onCreate}) =>
            _factory.openDatabase(
              path,
              options: OpenDatabaseOptions(version: version, onCreate: onCreate),
            )
        : (String path, {required int version, required OnDatabaseCreateFn onCreate}) =>
            openDatabase(path, version: version, onCreate: onCreate);

    _db = await openFn(
      dbPath,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE cached_rules (
            id TEXT PRIMARY KEY,
            country_code TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE cached_rates (
            pair TEXT PRIMARY KEY,
            payload_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE local_expenses (
            id TEXT PRIMARY KEY,
            trip_id TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            pending_sync INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE saved_stays (
            stay_id TEXT PRIMARY KEY
          )
        ''');
      },
    );
    return _db!;
  }

  @override
  Future<void> saveRulesPack(String countryCode, List<LocalRule> rules) async {
    final db = await _open();
    final batch = db.batch();
    final now = DateTime.now().toIso8601String();
    batch.delete('cached_rules', where: 'country_code = ?', whereArgs: [countryCode.toUpperCase()]);
    for (final rule in rules) {
      batch.insert(
        'cached_rules',
        {
          'id': rule.id,
          'country_code': countryCode.toUpperCase(),
          'payload_json': jsonEncode(rule.toJson()),
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<LocalRule>> getRulesForCountry(String countryCode) async {
    final db = await _open();
    final rows = await db.query(
      'cached_rules',
      where: 'country_code = ?',
      whereArgs: [countryCode.toUpperCase()],
    );
    return rows
        .map((r) => LocalRule.fromJson(jsonDecode(r['payload_json'] as String) as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<String>> getCachedCountryCodes() async {
    final db = await _open();
    final rows = await db.rawQuery('SELECT DISTINCT country_code FROM cached_rules');
    return rows.map((r) => r['country_code'] as String).toList();
  }

  @override
  Future<void> saveRate(LiveCurrencyRate rate) async {
    final db = await _open();
    await db.insert(
      'cached_rates',
      {
        'pair': '${rate.base}_${rate.target}',
        'payload_json': jsonEncode(rate.toJson()),
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<LiveCurrencyRate?> getRate(String base, String target) async {
    final db = await _open();
    final rows = await db.query(
      'cached_rates',
      where: 'pair = ?',
      whereArgs: ['${base.toUpperCase()}_${target.toUpperCase()}'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final json = jsonDecode(rows.first['payload_json'] as String) as Map<String, dynamic>;
    return LiveCurrencyRate.fromJson({...json, 'isCached': true});
  }

  @override
  Future<void> saveExpense(String tripId, TravelExpense expense) async {
    final db = await _open();
    await db.insert(
      'local_expenses',
      {
        'id': expense.id,
        'trip_id': tripId,
        'payload_json': jsonEncode(expense.toJson()),
        'pending_sync': expense.pendingSync ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteExpense(String expenseId) async {
    final db = await _open();
    await db.delete(
      'local_expenses',
      where: 'id = ?',
      whereArgs: [expenseId],
    );
  }

  @override
  Future<List<TravelExpense>> getExpenses(String tripId) async {
    final db = await _open();
    final rows = await db.query(
      'local_expenses',
      where: 'trip_id = ?',
      whereArgs: [tripId],
    );
    return rows
        .map((r) =>
            TravelExpense.fromJson(jsonDecode(r['payload_json'] as String) as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.spentAt.compareTo(a.spentAt));
  }

  @override
  Future<void> toggleSavedStay(String stayId) async {
    final db = await _open();
    final existing = await db.query('saved_stays', where: 'stay_id = ?', whereArgs: [stayId]);
    if (existing.isEmpty) {
      await db.insert('saved_stays', {'stay_id': stayId});
    } else {
      await db.delete('saved_stays', where: 'stay_id = ?', whereArgs: [stayId]);
    }
  }

  @override
  Future<Set<String>> getSavedStayIds() async {
    final db = await _open();
    final rows = await db.query('saved_stays');
    return rows.map((r) => r['stay_id'] as String).toSet();
  }

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
