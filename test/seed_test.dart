// The figures the seed data must produce (plan section 7).
import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/core/clock.dart';
import 'package:proffer/data/in_memory_repository.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:proffer/domain/calculations.dart';
import 'package:proffer/domain/models.dart';

void main() {
  final today = AppClock.today;
  final contacts = SeedData.contacts;
  final projects = SeedData.projects;
  final payments = SeedData.payments;
  final quotes = SeedData.quotes;
  final followUps = SeedData.followUps;
  final invoices = buildInvoices(projects, contacts, payments);
  final open = invoices.where((i) => i.remainingCents > 0).toList();
  final leads = contacts.where((c) => c.type == ContactType.lead).toList();

  int sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);

  test('collected, outstanding and expected', () {
    final collected = collectedInMonth(payments, today);
    final outstanding = sum(open.map((i) => i.remainingCents));

    expect(collected, 528000);
    expect(outstanding, 365000);
    expect(collected + outstanding, 893000);
  });

  test('open invoices split into pending and overdue', () {
    expect(open, hasLength(3));
    expect(
      sum(open.where((i) => !i.isOverdue(today)).map((i) => i.remainingCents)),
      290000,
    );
    expect(
      sum(open.where((i) => i.isOverdue(today)).map((i) => i.remainingCents)),
      75000,
    );
  });

  test('seven projects were fully paid this month', () {
    final paidThisMonth = invoices.where((invoice) {
      if (invoice.status != PaymentStatus.paid) return false;
      final last = payments
          .where((p) => p.projectId == invoice.project.id)
          .map((p) => p.date)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      return last.year == today.year && last.month == today.month;
    }).toList();

    expect(paidThisMonth, hasLength(7));
    expect(sum(paidThisMonth.map((i) => i.paidCents)), 403000);
  });

  test('six month cash flow', () {
    final months = [
      for (var back = 5; back >= 0; back--)
        collectedInMonth(payments, DateTime(today.year, today.month - back)),
    ];

    expect(months, [186000, 269000, 220000, 358000, 299000, 528000]);
    expect(sum(months), 1860000);
  });

  test('twelve leads and eight clients, split by stage', () {
    expect(leads, hasLength(12));
    expect(contacts.length - leads.length, 8);
    expect(
      [
        for (final stage in LeadStage.values)
          leads.where((c) => c.stage == stage).length,
      ],
      [4, 3, 3, 2],
    );
  });

  test('new this week and hot leads', () {
    final weekAgo = AppClock.now().subtract(const Duration(days: 7));
    expect(leads.where((c) => c.createdAt.isAfter(weekAgo)), hasLength(3));

    final newest = [...leads]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    expect(newest.take(2).map((c) => c.name), ['Sofia Anders', 'Elias Torres']);
  });

  test('five sent quotes', () {
    final sent = quotes.where((q) => q.status == QuoteStatus.sent).toList();
    expect(sent, hasLength(5));
    expect(sum(sent.map((q) => q.totalCents)), 685000);
  });

  test('three open follow-ups, one overdue', () {
    expect(followUps.where((f) => !f.isDone), hasLength(3));
    expect(followUps.where((f) => f.isOverdue(today)), hasLength(1));
    expect(followUps.where((f) => f.isDueToday(today)), hasLength(1));
  });

  test('every record points at one that exists, and ids are unique', () {
    final contactIds = contacts.map((c) => c.id).toSet();
    final projectIds = projects.map((p) => p.id).toSet();

    expect(contactIds, hasLength(contacts.length));
    expect(projectIds, hasLength(projects.length));
    expect(payments.map((p) => p.id).toSet(), hasLength(payments.length));
    expect(projects.every((p) => contactIds.contains(p.contactId)), isTrue);
    expect(quotes.every((q) => contactIds.contains(q.contactId)), isTrue);
    expect(followUps.every((f) => contactIds.contains(f.contactId)), isTrue);
    expect(payments.every((p) => projectIds.contains(p.projectId)), isTrue);
    expect(contacts.every((c) => c.email!.endsWith('@example.com')), isTrue);
  });

  test('the repository keeps seed order and announces changes', () async {
    final repository = InMemoryRepository<Project>(projects);
    var changes = 0;
    final subscription = repository.changes.listen((_) => changes++);

    final first = (await repository.getAll()).first;
    await repository.save(first.copyWith(title: 'Renamed'));
    expect((await repository.getAll()).first.title, 'Renamed');
    expect(await repository.getAll(), hasLength(15));

    await repository.delete('p15');
    await repository.delete('missing');
    expect(await repository.getById('p15'), isNull);

    await Future<void>.delayed(Duration.zero);
    expect(changes, 2);
    await subscription.cancel();
  });
}
