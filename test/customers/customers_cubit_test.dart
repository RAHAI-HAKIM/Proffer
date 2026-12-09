import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/data/in_memory_repository.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:proffer/domain/models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/features/customers/cubit/customers_cubit.dart';
import 'package:proffer/features/customers/widgets/customer_labels.dart';
import 'package:proffer/l10n/app_localizations.dart';

final en = lookupAppLocalizations(const Locale('en'));
final fr = lookupAppLocalizations(const Locale('fr'));

void main() {
  late InMemoryRepository<Contact> contacts;
  late CustomersCubit cubit;

  setUp(() async {
    contacts = InMemoryRepository(SeedData.contacts);
    cubit = CustomersCubit(
      contacts: contacts,
      followUps: InMemoryRepository(SeedData.followUps),
      projects: InMemoryRepository(SeedData.projects),
      payments: InMemoryRepository(SeedData.payments),
    );
    await cubit.load();
  });

  tearDown(() => cubit.close());

  test('counts leads, clients and stages', () {
    final s = cubit.state;
    expect(s.leadCount, 12);
    expect(s.clientCount, 8);
    expect(s.stageCounts, {
      LeadStage.newLead: 4,
      LeadStage.contacted: 3,
      LeadStage.qualified: 3,
      LeadStage.followUp: 2,
    });
  });

  test('recent sort puts Maya, Jonas and Sofia first', () {
    final names = cubit.state.visibleLeads.map((l) => l.contact.name);
    expect(names.take(4), [
      'Maya Chen',
      'Jonas Klein',
      'Sofia Anders',
      'Elias Torres',
    ]);
  });

  test('newest and name sorts', () {
    cubit.setSort(CustomerSort.newest);
    expect(cubit.state.visibleLeads.first.contact.name, 'Sofia Anders');
    cubit.setSort(CustomerSort.name);
    expect(cubit.state.visibleLeads.first.contact.name, 'Aya Mansouri');
  });

  test('search matches name, company and service', () {
    cubit.search('klein');
    expect(cubit.state.visibleLeads.map((l) => l.contact.id), ['l02']);
    cubit.search('booking');
    expect(cubit.state.visibleLeads.map((l) => l.contact.id), ['l10']);
    cubit.search('luma');
    expect(cubit.state.visibleLeads.map((l) => l.contact.id), ['l03']);
  });

  test('lead highlights by priority', () {
    final today = DateTime(2026, 6, 24);
    LeadHighlight of(String id) => cubit.state.leads
        .firstWhere((l) => l.contact.id == id)
        .highlight(today);
    expect(of('l01'), LeadHighlight.dueToday);
    expect(of('l04'), LeadHighlight.overdue);
    expect(of('l02'), LeadHighlight.budget);
    expect(of('l03'), LeadHighlight.added);
  });

  test('client outstanding and latest project', () {
    ClientRow of(String id) =>
        cubit.state.clients.firstWhere((c) => c.contact.id == id);
    expect(of('c01').outstandingCents, 165000);
    expect(of('c02').outstandingCents, 75000);
    expect(of('c03').outstandingCents, 0);
  });

  test('a saved lead shows up at once', () async {
    await contacts.save(
      Contact(
        id: 'new',
        type: ContactType.lead,
        name: 'Test Lead',
        stage: LeadStage.newLead,
        createdAt: DateTime(2026, 6, 24, 9),
        updatedAt: DateTime(2026, 6, 24, 9),
      ),
    );
    await cubit.load();
    expect(cubit.state.leadCount, 13);
  });

  test('added ago', () {
    final now = DateTime(2026, 6, 24, 9);
    expect(addedAgo(en, DateTime(2026, 6, 24, 7), now), 'Added 2h ago');
    expect(addedAgo(fr, DateTime(2026, 6, 24, 7), now), 'Ajouté il y a 2 h');
    expect(addedAgo(en, DateTime(2026, 6, 21, 9), now), 'Added 3d ago');
    expect(addedAgo(en, now, now), 'Added just now');
  });
}
