// A client is the same whether it was added, converted or won by a quote.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/app/app_services.dart';
import 'package:proffer/data/app_repositories.dart';
import 'package:proffer/domain/accept_quote.dart';
import 'package:proffer/domain/client_records.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/customers/cubit/add_contact_cubit.dart';
import 'package:proffer/features/customers/cubit/contact_detail_cubit.dart';

import '../support/test_support.dart';

final _now = DateTime(2026, 6, 24, 9);

const FirstProject _project = (
  title: 'Product design',
  priceCents: 180000,
  status: ProjectStatus.inProgress,
  deadline: null,
);

Future<ContactDetailCubit> _open(AppRepositories repos, String id) async {
  final cubit = ContactDetailCubit(contactId: id, repositories: repos);
  addTearDown(cubit.close);
  await cubit.load();
  return cubit;
}

Future<List<Project>> _projectsOf(AppRepositories repos, String id) async =>
    (await repos.projects.getAll()).where((p) => p.contactId == id).toList();

void main() {
  late AppRepositories repos;
  setUp(() => repos = AppServices.fake().repositories);

  test('converting gives the same client as adding one', () async {
    final added = buildContactRecords(
      const ContactDraft(
        type: ContactType.client,
        name: 'Sofia Anders',
        service: 'Product design',
        priceCents: 180000,
        status: ProjectStatus.inProgress,
      ),
      now: _now,
    );

    final sofia = await _open(repos, 'l03');
    await sofia.convertToClient(project: _project);
    final converted = (await repos.contacts.getById('l03'))!;
    final projects = await _projectsOf(repos, 'l03');

    expect(converted.type, added.contact.type);
    expect(converted.stage, isNull);
    expect(converted.plannedStatus, isNull);
    expect(converted.updatedAt, _now);
    expect(projects, hasLength(1));
    final project = projects.single;
    expect(project.title, added.project!.title);
    expect(project.agreedPriceCents, added.project!.agreedPriceCents);
    expect(project.status, added.project!.status);
    expect(project.createdAt, _now);
  });

  test('a lead that already has a project gets no second one', () async {
    final maya = await _open(repos, 'l01'); // has project p01
    await maya.convertToClient(project: _project);
    expect(await _projectsOf(repos, 'l01'), hasLength(1));
    expect((await repos.contacts.getById('l01'))!.type, ContactType.client);

    // Converting again changes nothing.
    await maya.load();
    await maya.convertToClient(project: _project);
    expect(await _projectsOf(repos, 'l01'), hasLength(1));
  });

  test('accepting a quote promotes the lead the same way', () async {
    final jonas = (await repos.contacts.getById('l02'))!;
    final quote = (await repos.quotes.getById('q01'))!;
    final accepted = acceptQuote(
      quote: quote.copyWith(status: QuoteStatus.sent),
      contact: jonas,
      existingProjects: await repos.projects.getAll(),
      projectId: 'new',
      createdAt: _now,
    );
    final promoted = promoteToClient(jonas, _now);
    expect(accepted.contact.type, promoted.type);
    expect(accepted.contact.stage, promoted.stage);
    expect(accepted.contact.plannedStatus, promoted.plannedStatus);
    expect(accepted.contact.budgetCents, promoted.budgetCents);
    expect(accepted.contact.updatedAt, promoted.updatedAt);
  });

  test('no title or no price means no project, as when adding', () {
    for (final (title, price) in [(null, 100), ('  ', 100), ('Logo', null)]) {
      expect(
        clientProject(
          id: 'x',
          contactId: 'c',
          title: title,
          agreedPriceCents: price,
          status: ProjectStatus.inProgress,
          createdAt: _now,
        ),
        isNull,
      );
    }
  });

  group('on the contact screen', () {
    setUpAll(loadFonts);

    Future<void> scrollTo(WidgetTester tester, String text) async {
      for (var i = 0; i < 20 && find.text(text).evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -200));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text(text).first);
      await tester.pumpAndSettle();
    }

    testWidgets('converting asks for the first project, prefilled', (
      tester,
    ) async {
      usePhone(tester);
      await tester.pumpWidget(
        ProfferApp(services: await signedInTestServices()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Customers').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sofia Anders'));
      await tester.pumpAndSettle();

      await scrollTo(tester, 'Convert to client');
      await tester.tap(find.text('Convert to client'));
      await tester.pumpAndSettle();
      expect(find.text('Convert Sofia Anders to a client'), findsOneWidget);
      expect(find.text('Product design'), findsWidgets); // prefilled

      await tester.enterText(find.byType(TextFormField).at(1), '1,800');
      await tester.tap(find.text('Convert to client').last);
      await tester.pumpAndSettle();

      expect(find.text('Sofia Anders is now a client'), findsOneWidget);
      await scrollTo(tester, 'Quotes & projects');
      expect(find.text('Project · \$1,800'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
