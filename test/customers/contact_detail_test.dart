import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/app/app_services.dart';
import 'package:proffer/data/app_database.dart';
import 'package:proffer/data/app_repositories.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/customers/cubit/add_contact_cubit.dart';
import 'package:proffer/features/customers/cubit/contact_detail_cubit.dart';
import 'package:proffer/features/customers/screens/contact_detail_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/test_support.dart';

void main() {
  setUpAll(loadFonts);

  group('ContactDetailCubit', () {
    late AppRepositories repos;

    Future<ContactDetailCubit> open(String id) async {
      final cubit = ContactDetailCubit(contactId: id, repositories: repos);
      addTearDown(cubit.close);
      await cubit.load();
      return cubit;
    }

    setUp(() => repos = AppServices.fake().repositories);

    test('loads the contact, its follow-ups, quotes and projects', () async {
      final maya = await open('l01');
      expect(maya.state.contact?.name, 'Maya Chen');
      expect(maya.state.followUps.map((f) => f.id), ['f01']);
      expect(maya.state.projects.map((p) => p.id), ['p01']);
      expect(maya.state.openFollowUps, 1);

      final jonas = await open('l02');
      expect(jonas.state.quotes.map((q) => q.id), ['q01']);
    });

    test('a contact with a project or quote cannot be deleted', () async {
      expect(await (await open('l01')).delete(), DeleteResult.inUse);
      expect(await (await open('l02')).delete(), DeleteResult.inUse);
      expect(await repos.contacts.getById('l01'), isNotNull);
    });

    test('deleting removes the contact and its follow-ups', () async {
      final elias = await open('l04');
      expect(await elias.delete(), DeleteResult.deleted);
      expect(await repos.contacts.getById('l04'), isNull);
      expect(await repos.followUps.getById('f02'), isNull);
      await elias.load();
      expect(elias.state.contact, isNull);
    });

    test('converting a lead clears its lead-only fields', () async {
      final leo = await open('l05');
      await leo.convertToClient();
      final client = (await repos.contacts.getById('l05'))!;
      expect(client.type, ContactType.client);
      expect(client.stage, isNull);
      expect(client.plannedStatus, isNull);
      expect(client.updatedAt, DateTime(2026, 6, 24, 9));
      expect(client.createdAt, DateTime(2026, 6, 19));
    });
  });

  test('editing can clear a field and keeps id, type and creation date', () {
    final maya = SeedData.contacts.firstWhere((c) => c.id == 'l01');
    final edited = updateContactFromDraft(
      maya,
      const ContactDraft(
        type: ContactType.lead,
        name: ' Maya C. ',
        company: 'Northstar',
        email: '',
        service: 'Website redesign',
        priceCents: 300000,
      ),
      DateTime(2026, 6, 24, 9),
    );
    expect(edited.id, 'l01');
    expect(edited.name, 'Maya C.');
    expect(edited.email, isNull);
    expect(edited.budgetCents, 300000);
    expect(edited.stage, maya.stage);
    expect(edited.createdAt, maya.createdAt);
  });

  test('a deleted lead is gone after a restart (SQLite)', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('proffer_b1');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/proffer.db';

    var db = await AppDatabase.open(factory: databaseFactoryFfi, path: path);
    var repos = AppRepositories.sqlite(db);
    await seedDemoData(repos);
    final sofia = ContactDetailCubit(contactId: 'l03', repositories: repos);
    await sofia.load();
    expect(await sofia.delete(), DeleteResult.deleted);
    final maya = ContactDetailCubit(contactId: 'l01', repositories: repos);
    await maya.load();
    expect(await maya.delete(), DeleteResult.inUse);
    await sofia.close();
    await maya.close();
    await repos.close();

    db = await AppDatabase.open(factory: databaseFactoryFfi, path: path);
    repos = AppRepositories.sqlite(db);
    expect(await repos.contacts.getById('l03'), isNull);
    expect(await repos.contacts.getById('l01'), isNotNull);
    await repos.close();
  });

  group('detail screen', () {
    // The list builds lazily, so ensureVisible cannot find what is far down.
    Future<void> scrollTo(WidgetTester tester, String text) async {
      await tester.dragUntilVisible(
        find.text(text),
        find.byType(ListView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openMaya(WidgetTester tester) async {
      usePhone(tester);
      await tester.pumpWidget(
        ProfferApp(services: await signedInTestServices()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Customers').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Maya Chen'));
      await tester.pumpAndSettle();
      expect(find.byType(ContactDetailScreen), findsOneWidget);
    }

    testWidgets('a card opens the detail screen', (tester) async {
      await openMaya(tester);
      expect(find.text('Northstar Studio'), findsOneWidget);
      expect(find.text('Website redesign'), findsWidgets);
      await scrollTo(tester, 'Convert to client');
      expect(find.text('Convert to client'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('edit shows at once and delete is refused for Maya', (
      tester,
    ) async {
      await openMaya(tester);
      await scrollTo(tester, 'Edit');
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit lead'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Maya Chen'),
        'Maya Lee',
      );
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Maya Lee'), findsWidgets);
      // Let the "Changes saved" snackbar go away.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await scrollTo(tester, 'Delete');
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(
        find.text(
          "This contact has quotes or projects, so it can't be deleted.",
        ),
        findsOneWidget,
      );
      expect(find.byType(ContactDetailScreen), findsOneWidget);
    });

    testWidgets('converting moves the lead to Clients', (tester) async {
      await openMaya(tester);
      await scrollTo(tester, 'Convert to client');
      await tester.tap(find.text('Convert to client'));
      await tester.pumpAndSettle();
      expect(find.text('Convert to client'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('11'), findsOneWidget); // leads
      expect(find.text('9'), findsOneWidget); // clients
    });
  });
}
