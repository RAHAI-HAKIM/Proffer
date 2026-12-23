import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/core/clock.dart';
import 'package:proffer/data/app_database.dart';
import 'package:proffer/data/app_repositories.dart';
import 'package:proffer/data/contact_rules.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:proffer/domain/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/test_support.dart';

void main() {
  late AppDatabase database;
  late AppRepositories repositories;

  setUp(() async {
    sqfliteFfiInit();
    database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repositories = AppRepositories.sqlite(database);
  });

  tearDown(() async {
    await repositories.close();
    useFixedClock();
  });

  test('saving a parent update does not cascade-delete its children', () async {
    final contact = SeedData.contacts.first;
    await repositories.contacts.save(contact);
    final followUp = SeedData.followUps.first;
    await repositories.followUps.save(followUp);

    await repositories.contacts.save(contact.copyWith(name: 'Maya updated'));

    expect(
      (await repositories.contacts.getById(contact.id))?.name,
      'Maya updated',
    );
    final storedFollowUp = await repositories.followUps.getById(followUp.id);
    expect(storedFollowUp?.contactId, followUp.contactId);
    expect(storedFollowUp?.dueDate, followUp.dueDate);
  });

  test(
    'quote and its line items save and roll back as one transaction',
    () async {
      final quote = SeedData.quotes.first;
      final contact = SeedData.contacts.firstWhere(
        (contact) => contact.id == quote.contactId,
      );
      await repositories.contacts.save(contact);
      await repositories.quotes.save(quote);

      final updated = quote.copyWith(title: 'Updated quote');
      await repositories.quotes.save(updated);
      final storedUpdated = await repositories.quotes.getById(quote.id);
      expect(storedUpdated?.title, updated.title);
      expect(storedUpdated?.items.single.id, updated.items.single.id);

      final duplicateItems = [
        quote.items.first,
        LineItem(
          id: quote.items.first.id,
          name: 'Duplicate id',
          quantity: 1,
          unitPriceCents: 500,
        ),
      ];
      final invalid = quote.copyWith(
        title: 'Must roll back',
        items: duplicateItems,
      );
      await expectLater(
        repositories.quotes.save(invalid),
        throwsA(isA<Exception>()),
      );
      final afterFailure = await repositories.quotes.getById(quote.id);
      expect(afterFailure?.title, updated.title);
      expect(afterFailure?.items.single.id, updated.items.single.id);
    },
  );

  test(
    'contact deletion is refused while quotes or projects reference it',
    () async {
      final contact = SeedData.contacts.first;
      await repositories.contacts.save(contact);
      final project = SeedData.projects.first.copyWith(contactId: contact.id);
      await repositories.projects.save(project);

      await expectLater(
        repositories.deleteContact(contact.id),
        throwsA(isA<ContactInUseException>()),
      );
      await repositories.projects.delete(project.id);

      final quote = SeedData.quotes.first.copyWith(contactId: contact.id);
      await repositories.quotes.save(quote);
      await expectLater(
        repositories.deleteContact(contact.id),
        throwsA(isA<ContactInUseException>()),
      );
      await repositories.quotes.delete(quote.id);

      await repositories.deleteContact(contact.id);
      expect(await repositories.contacts.getById(contact.id), isNull);
    },
  );

  test(
    'contact deletion queues cascaded follow-up deletes atomically',
    () async {
      final contact = SeedData.contacts.first;
      await repositories.contacts.save(contact);
      final followUp = SeedData.followUps.first;
      await repositories.followUps.save(followUp);

      await repositories.deleteContact(contact.id);

      expect(await repositories.followUps.getById(followUp.id), isNull);
      final mutations = await repositories.syncOutbox!.getPending();
      expect(
        mutations
            .where((mutation) => mutation.operation == 'delete')
            .map((mutation) => '${mutation.entityType}:${mutation.entityId}'),
        ['followUps:${followUp.id}', 'contacts:${contact.id}'],
      );
    },
  );

  test('seed dates move together with the real app clock', () async {
    AppClock.now = () => DateTime(2026, 12, 9, 9);
    await seedDemoData(repositories);

    final original = SeedData.contacts.first;
    final shifted = await repositories.contacts.getById(original.id);
    expect(shifted?.createdAt, DateTime(2026, 11, 27, 0));
    expect(shifted?.updatedAt, DateTime(2026, 12, 9, 8, 30));
    expect(AppClock.today, DateTime(2026, 12, 9));
  });
}
