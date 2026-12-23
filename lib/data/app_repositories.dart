import '../domain/models.dart';
import '../domain/repository.dart';
import 'app_database.dart';
import 'contact_rules.dart';
import 'mappers.dart';
import 'remote/sqlite_sync_outbox.dart';
import 'sqlite_repository.dart';

class AppRepositories {
  const AppRepositories({
    required this.contacts,
    required this.followUps,
    required this.projects,
    required this.quotes,
    required this.payments,
    this.database,
    this.syncOutbox,
  });

  final Repository<Contact> contacts;
  final Repository<FollowUp> followUps;
  final Repository<Project> projects;
  final Repository<Quote> quotes;
  final Repository<Payment> payments;
  final AppDatabase? database;

  factory AppRepositories.sqlite(AppDatabase database) {
    final outbox = SqliteSyncOutbox(database);
    return AppRepositories(
      database: database,
      syncOutbox: outbox,
      contacts: SqliteContactRepository(database, outbox: outbox),
      followUps: SqliteRepository<FollowUp>(
        database: database,
        table: 'follow_ups',
        toMap: followUpToMap,
        fromMap: followUpFromMap,
        outbox: outbox,
        entityType: 'followUps',
      ),
      projects: SqliteRepository<Project>(
        database: database,
        table: 'projects',
        toMap: projectToMap,
        fromMap: projectFromMap,
        outbox: outbox,
        entityType: 'projects',
      ),
      quotes: SqliteQuoteRepository(database, outbox: outbox),
      payments: SqliteRepository<Payment>(
        database: database,
        table: 'payments',
        toMap: paymentToMap,
        fromMap: paymentFromMap,
        outbox: outbox,
        entityType: 'payments',
      ),
    );
  }

  final SqliteSyncOutbox? syncOutbox;

  Future<void> deleteContact(String id) async {
    final contacts = this.contacts;
    switch (contacts) {
      case ContactDeleteRules guarded:
        await guarded.deleteContact(id);
      default:
        await contacts.delete(id);
    }
  }

  Future<void> clearAll() async {
    if (database case final database?) {
      await database.clearAll();
      return;
    }
    await _clearRepositories();
  }

  Future<void> clearEntities() async {
    if (database case final database?) {
      await database.clearEntities();
      return;
    }
    await _clearRepositories();
  }

  Future<void> _clearRepositories() async {
    for (final repository in [
      payments,
      projects,
      quotes,
      followUps,
      contacts,
    ]) {
      if (repository case ClearableRepository clearable) {
        await clearable.clear();
      } else {
        for (final item in await repository.getAll()) {
          await repository.delete(item.id);
        }
      }
    }
  }

  Future<void> close() async {
    if (database case final database?) await database.close();
    for (final repository in [
      contacts,
      followUps,
      projects,
      quotes,
      payments,
    ]) {
      if (repository is SqliteRepository) await repository.close();
    }
  }
}
