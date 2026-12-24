import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../domain/entity.dart';
import '../domain/models.dart';
import '../domain/repository.dart';
import 'app_database.dart';
import 'contact_rules.dart';
import 'mappers.dart';
import 'remote/sqlite_sync_outbox.dart';

typedef EntityToMap<T extends Entity> = Map<String, Object?> Function(T item);
typedef EntityFromMap<T extends Entity> = T Function(Map<String, Object?> map);

class SqliteRepository<T extends Entity> implements Repository<T> {
  SqliteRepository({
    required this.database,
    required this.table,
    required this.toMap,
    required this.fromMap,
    this.outbox,
    this.entityType,
  }) : assert((outbox == null) == (entityType == null));

  final AppDatabase database;
  final String table;
  final EntityToMap<T> toMap;
  final EntityFromMap<T> fromMap;
  final SqliteSyncOutbox? outbox;
  final String? entityType;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<List<T>> getAll() async {
    final rows = await database.database.query(table, orderBy: 'rowid');
    return rows.map(fromMap).toList(growable: false);
  }

  @override
  Future<T?> getById(String id) async {
    final rows = await database.database.query(
      table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : fromMap(rows.single);
  }

  @override
  Future<void> save(T item) async {
    await database.database.transaction((transaction) async {
      final values = toMap(item);
      await saveRow(transaction, item, values);
      await outbox?.enqueue(
        transaction,
        entityType: entityType!,
        entityId: item.id,
        operation: 'upsert',
        payload: values,
      );
    });
    notifyChanged();
  }

  Future<void> saveRow(
    DatabaseExecutor executor,
    T item,
    Map<String, Object?> values,
  ) async {
    final updateValues = Map<String, Object?>.of(values)..remove('id');
    final updated = await executor.update(
      table,
      updateValues,
      where: 'id = ?',
      whereArgs: [item.id],
    );
    if (updated == 0) {
      await executor.insert(table, values);
    }
  }

  @override
  Future<void> delete(String id) async {
    var deleted = 0;
    await database.database.transaction((transaction) async {
      deleted = await transaction.delete(
        table,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (deleted > 0) {
        await outbox?.enqueue(
          transaction,
          entityType: entityType!,
          entityId: id,
          operation: 'delete',
          payload: {'id': id},
        );
      }
    });
    if (deleted > 0) notifyChanged();
  }

  void notifyChanged() => _changes.add(null);

  Future<void> close() => _changes.close();
}

class SqliteContactRepository extends SqliteRepository<Contact>
    implements ContactDeleteRules {
  SqliteContactRepository(
    AppDatabase database, {
    required SqliteSyncOutbox outbox,
  }) : super(
         database: database,
         table: 'contacts',
         toMap: contactToMap,
         fromMap: contactFromMap,
         outbox: outbox,
         entityType: 'contacts',
       );

  @override
  Future<void> delete(String id) => deleteContact(id);

  @override
  Future<void> deleteContact(String id) async {
    var deleted = 0;
    await database.database.transaction((transaction) async {
      final quote = Sqflite.firstIntValue(
        await transaction.rawQuery(
          'SELECT COUNT(*) FROM quotes WHERE contact_id = ?',
          [id],
        ),
      );
      final project = Sqflite.firstIntValue(
        await transaction.rawQuery(
          'SELECT COUNT(*) FROM projects WHERE contact_id = ?',
          [id],
        ),
      );
      if ((quote ?? 0) > 0 || (project ?? 0) > 0) {
        throw const ContactInUseException();
      }
      final followUps = await transaction.query(
        'follow_ups',
        columns: ['id'],
        where: 'contact_id = ?',
        whereArgs: [id],
      );
      deleted = await transaction.delete(
        'contacts',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (deleted > 0) {
        for (final followUp in followUps) {
          final followUpId = followUp['id']! as String;
          await outbox!.enqueue(
            transaction,
            entityType: 'followUps',
            entityId: followUpId,
            operation: 'delete',
            payload: {'id': followUpId},
          );
        }
        await outbox!.enqueue(
          transaction,
          entityType: entityType!,
          entityId: id,
          operation: 'delete',
          payload: {'id': id},
        );
      }
    });
    if (deleted > 0) notifyChanged();
  }
}

class SqliteQuoteRepository extends SqliteRepository<Quote> {
  SqliteQuoteRepository(
    AppDatabase database, {
    required SqliteSyncOutbox outbox,
  }) : super(
         database: database,
         table: 'quotes',
         toMap: quoteToMap,
         fromMap: quoteFromMap,
         outbox: outbox,
         entityType: 'quotes',
       );

  @override
  Future<List<Quote>> getAll() async {
    final quotes = await database.database.query('quotes', orderBy: 'rowid');
    return [for (final quote in quotes) await _withItems(quote)];
  }

  @override
  Future<Quote?> getById(String id) async {
    final quotes = await database.database.query(
      'quotes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return quotes.isEmpty ? null : _withItems(quotes.single);
  }

  @override
  Future<void> save(Quote item) async {
    await database.database.transaction((transaction) async {
      final payload = quoteToMap(item);
      final values = Map<String, Object?>.of(payload)..remove('items');
      await saveRow(transaction, item, values);
      await transaction.delete(
        'line_items',
        where: 'quote_id = ?',
        whereArgs: [item.id],
      );
      for (var index = 0; index < item.items.length; index++) {
        await transaction.insert('line_items', {
          ...lineItemToMap(item.items[index]),
          'quote_id': item.id,
          'position': index,
        });
      }
      await outbox!.enqueue(
        transaction,
        entityType: entityType!,
        entityId: item.id,
        operation: 'upsert',
        payload: payload,
      );
    });
    notifyChanged();
  }

  Future<Quote> _withItems(Map<String, Object?> quote) async {
    final items = await database.database.query(
      'line_items',
      columns: ['id', 'name', 'quantity', 'unit_price_cents'],
      where: 'quote_id = ?',
      whereArgs: [quote['id']],
      orderBy: 'position',
    );
    return quoteFromMap({...quote, 'items': items});
  }
}
