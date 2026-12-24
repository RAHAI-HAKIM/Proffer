import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase(this.database);

  final Database database;

  static const _schema = [
    '''
    CREATE TABLE contacts(
      id TEXT PRIMARY KEY, type TEXT NOT NULL, name TEXT NOT NULL,
      company TEXT, email TEXT, phone TEXT, service TEXT, budget_cents INTEGER,
      stage TEXT, planned_status TEXT, notes TEXT, created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE follow_ups(
      id TEXT PRIMARY KEY,
      contact_id TEXT NOT NULL REFERENCES contacts(id) ON DELETE CASCADE,
      due_date TEXT NOT NULL, note TEXT, completed_at TEXT
    )
    ''',
    '''
    CREATE TABLE quotes(
      id TEXT PRIMARY KEY, contact_id TEXT NOT NULL REFERENCES contacts(id),
      title TEXT NOT NULL, issue_date TEXT NOT NULL, valid_until TEXT NOT NULL,
      discount_cents INTEGER NOT NULL DEFAULT 0, status TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE line_items(
      id TEXT PRIMARY KEY,
      quote_id TEXT NOT NULL REFERENCES quotes(id) ON DELETE CASCADE,
      position INTEGER NOT NULL, name TEXT NOT NULL, quantity INTEGER NOT NULL,
      unit_price_cents INTEGER NOT NULL
    )
    ''',
    '''
    CREATE TABLE projects(
      id TEXT PRIMARY KEY, contact_id TEXT NOT NULL REFERENCES contacts(id),
      quote_id TEXT REFERENCES quotes(id), title TEXT NOT NULL,
      agreed_price_cents INTEGER NOT NULL, status TEXT NOT NULL, deadline TEXT,
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE payments(
      id TEXT PRIMARY KEY,
      project_id TEXT NOT NULL REFERENCES projects(id),
      amount_cents INTEGER NOT NULL CHECK(amount_cents > 0),
      date TEXT NOT NULL, method TEXT NOT NULL, note TEXT
    )
    ''',
    '''
    CREATE TABLE sync_outbox(
      mutation_id TEXT PRIMARY KEY,
      uid TEXT,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      operation TEXT NOT NULL,
      payload TEXT NOT NULL,
      base_revision INTEGER NOT NULL,
      client_updated_at TEXT NOT NULL,
      source_device_id TEXT NOT NULL,
      attempt_count INTEGER NOT NULL DEFAULT 0,
      last_error TEXT,
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE sync_revisions(
      uid TEXT NOT NULL,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      revision INTEGER NOT NULL,
      PRIMARY KEY(uid, entity_type, entity_id)
    )
    ''',
    'CREATE TABLE sync_state(key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    '''
    CREATE TABLE device_identity(
      id INTEGER PRIMARY KEY CHECK(id = 1),
      device_id TEXT NOT NULL
    )
    ''',
  ];

  static Future<AppDatabase> open({
    String? path,
    DatabaseFactory? factory,
  }) async {
    final selectedFactory = factory ?? databaseFactory;
    final databasePath =
        path ?? p.join(await selectedFactory.getDatabasesPath(), 'proffer.db');
    final db = await selectedFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (database, _) async {
          for (final statement in _schema) {
            await database.execute(statement);
          }
        },
        onUpgrade: (database, oldVersion, _) async {
          if (oldVersion < 2) {
            for (final statement in _schema.skip(6)) {
              await database.execute(statement);
            }
          }
        },
      ),
    );
    return AppDatabase(db);
  }

  Future<void> clearEntities() => database.transaction(_clearEntities);

  Future<void> clearAll() => database.transaction((transaction) async {
    await _clearEntities(transaction);
    for (final table in ['sync_outbox', 'sync_revisions', 'sync_state']) {
      await transaction.delete(table);
    }
  });

  Future<void> _clearEntities(DatabaseExecutor executor) async {
    for (final table in [
      'payments',
      'projects',
      'line_items',
      'quotes',
      'follow_ups',
      'contacts',
    ]) {
      await executor.delete(table);
    }
  }

  Future<void> close() => database.close();
}
