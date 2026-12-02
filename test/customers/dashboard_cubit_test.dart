// The dashboard figures must equal plan section 7, and follow changes.
import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/core/clock.dart';
import 'package:proffer/data/in_memory_repository.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/dashboard/cubit/dashboard_cubit.dart';

void main() {
  late InMemoryRepository<Contact> contacts;
  late InMemoryRepository<FollowUp> followUps;
  late InMemoryRepository<Payment> payments;
  late DashboardCubit cubit;

  setUp(() async {
    contacts = InMemoryRepository(SeedData.contacts);
    followUps = InMemoryRepository(SeedData.followUps);
    payments = InMemoryRepository(SeedData.payments);
    cubit = DashboardCubit(
      contacts: contacts,
      followUps: followUps,
      projects: InMemoryRepository(SeedData.projects),
      quotes: InMemoryRepository(SeedData.quotes),
      payments: payments,
    );
    await cubit.load();
  });

  tearDown(() => cubit.close());

  test('seed figures', () {
    final d = cubit.state;
    expect(d.collectedCents, 528000);
    expect(d.outstandingCents, 365000);
    expect(d.expectedCents, 893000);
    expect(d.hotLeads.map((c) => c.name), ['Sofia Anders', 'Elias Torres']);
    expect(d.activeLeads, 12);
    expect(d.newLeadsThisWeek, 3);
    expect(d.openQuotes, 5);
    expect(d.openQuotesCents, 685000);
    expect(d.openFollowUps, 3);
    expect(d.overdueFollowUps, 1);
    expect(d.paidInvoices, 7);
  });

  test("today's focus and recent activity", () {
    final d = cubit.state;
    expect(d.focus.map((f) => f.contact.id), ['l04', 'l01']);
    expect(d.activity, hasLength(5));
    expect(d.activity.first.title, 'New lead: Sofia Anders');
    expect(d.activity[2].kind, ActivityKind.payment);
    expect(d.activity[2].amountCents, 30000);
  });

  test('figures change after adding a lead', () async {
    final now = AppClock.now();
    await contacts.save(
      Contact(
        id: 'x',
        type: ContactType.lead,
        name: 'New One',
        stage: LeadStage.newLead,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await cubit.load();
    expect(cubit.state.activeLeads, 13);
    expect(cubit.state.newLeadsThisWeek, 4);
    expect(cubit.state.hotLeads.first.name, 'New One');
  });

  test('figures change after recording a payment', () async {
    await payments.save(
      Payment(
        id: 'x',
        projectId: 'p01',
        amountCents: 62500,
        date: AppClock.today,
        method: PaymentMethod.cash,
      ),
    );
    await cubit.load();
    expect(cubit.state.collectedCents, 590500);
    expect(cubit.state.outstandingCents, 302500);
  });

  test('marking a follow-up done lowers the count', () async {
    final f = (await followUps.getById('f02'))!;
    await followUps.save(f.copyWith(completedAt: AppClock.now()));
    await cubit.load();
    expect(cubit.state.openFollowUps, 2);
    expect(cubit.state.overdueFollowUps, 0);
  });
}
