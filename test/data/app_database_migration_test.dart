import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proffer/data/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'upgrades the existing SQLite schema with durable sync tables',
    () async {
      sqfliteFfiInit();
      final directory = await Directory.systemTemp.createTemp(
        'proffer-database-migration-',
      );
      final path = p.join(directory.path, 'legacy.db');
      final original = await AppDatabase.open(
        factory: databaseFactoryFfi,
        path: path,
      );
      for (final table in [
        'sync_outbox',
        'sync_revisions',
        'sync_state',
        'device_identity',
      ]) {
        await original.database.execute('DROP TABLE $table');
      }
      await original.database.execute('PRAGMA user_version = 1');
      await original.close();

      final migrated = await AppDatabase.open(
        factory: databaseFactoryFfi,
        path: path,
      );
      final tables = await migrated.database.query(
        'sqlite_master',
        columns: ['name'],
        where: 'type = ?',
        whereArgs: ['table'],
      );
      await migrated.close();
      await directory.delete(recursive: true);

      expect(
        tables.map((row) => row['name']),
        containsAll([
          'sync_outbox',
          'sync_revisions',
          'sync_state',
          'device_identity',
        ]),
      );
    },
  );
}
