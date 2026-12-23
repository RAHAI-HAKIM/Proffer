/// Dummy data for the MVP. All names, emails and phone numbers are invented.
/// It matches the figures in the design on 24 June 2026.
library;

import '../domain/models.dart';
import '../core/clock.dart';
import 'app_repositories.dart';

abstract final class SeedData {
  static List<Contact> get contacts => [..._leads, ..._clients];

  static List<FollowUp> get followUps => [
    FollowUp(
      id: 'f01',
      contactId: 'l01',
      dueDate: _day(6, 24),
      note: 'Confirm redesign scope',
    ),
    FollowUp(
      id: 'f02',
      contactId: 'l04',
      dueDate: _day(6, 23),
      note: 'Send portfolio examples',
    ),
    FollowUp(
      id: 'f03',
      contactId: 'l02',
      dueDate: _day(6, 26),
      note: 'Check on brand proposal',
    ),
  ];

  /// The order matters: the payments screen lists open invoices in this order.
  static List<Project> get projects => [
    _project(
      'p01',
      'l01',
      'Website redesign',
      2500,
      _day(7, 15),
      ProjectStatus.inProgress,
    ),
    _project(
      'p02',
      'c01',
      'Mobile menu app',
      1650,
      _day(6, 30),
      ProjectStatus.inProgress,
    ),
    _project('p03', 'c02', 'Packaging design', 750, _day(6, 10)),
    _project('p04', 'c03', 'Dashboard UI', 900, _day(6, 5)),
    _project('p05', 'c04', 'Intake form', 800, _day(6, 8)),
    _project('p06', 'c05', 'Trip brochure', 650, _day(6, 12)),
    _project('p07', 'c06', 'Mood board', 500, _day(6, 14)),
    _project('p08', 'c07', 'Class flyer', 480, _day(6, 17)),
    _project('p09', 'c08', 'Label design', 400, _day(6, 19)),
    _project('p10', 'c01', 'Menu photos edit', 300, _day(6, 20)),
    _project('p11', 'c03', 'API integration', 1860, _day(1, 20)),
    _project('p12', 'c04', 'Client portal', 2690, _day(2, 18)),
    _project('p13', 'c05', 'Booking site', 2200, _day(3, 16)),
    _project('p14', 'c06', 'Shop redesign', 3580, _day(4, 22)),
    _project('p15', 'c07', 'Member app UI', 2990, _day(5, 21)),
  ];

  static List<Quote> get quotes => [
    _quote('q01', 'l02', 'Brand identity proposal', 2400),
    _quote('q02', 'l11', 'Inventory dashboard', 1650),
    _quote('q03', 'l12', 'Design system', 1200),
    _quote('q04', 'l08', 'Event branding', 900),
    _quote('q05', 'c01', 'Menu app extras', 700),
  ];

  static List<Payment> get payments => [
    _payment(1, 'p01', 1250, _day(6, 10), PaymentMethod.bankTransfer),
    _payment(2, 'p04', 900, _day(6, 4), PaymentMethod.bankTransfer),
    _payment(3, 'p05', 800, _day(6, 7), PaymentMethod.card),
    _payment(4, 'p06', 650, _day(6, 11), PaymentMethod.cash),
    _payment(5, 'p07', 500, _day(6, 13), PaymentMethod.bankTransfer),
    _payment(6, 'p08', 480, _day(6, 16), PaymentMethod.card),
    _payment(7, 'p09', 400, _day(6, 18), PaymentMethod.cash),
    _payment(8, 'p10', 300, _day(6, 20), PaymentMethod.bankTransfer),
    _payment(9, 'p11', 1860, _day(1, 20), PaymentMethod.bankTransfer),
    _payment(10, 'p12', 2690, _day(2, 18), PaymentMethod.bankTransfer),
    _payment(11, 'p13', 2200, _day(3, 16), PaymentMethod.card),
    _payment(12, 'p14', 3580, _day(4, 22), PaymentMethod.bankTransfer),
    _payment(13, 'p15', 2990, _day(5, 21), PaymentMethod.bankTransfer),
  ];

  static List<Contact> get _leads => [
    _lead(
      1,
      'Maya Chen',
      'Northstar Studio',
      'Website redesign',
      LeadStage.followUp,
      2500,
      _day(6, 12),
      _day(6, 24, 8, 30),
    ),
    _lead(
      2,
      'Jonas Klein',
      'Klein & Co.',
      'Brand identity',
      LeadStage.qualified,
      2400,
      _day(6, 9),
      _day(6, 24, 8),
    ),
    _lead(
      3,
      'Sofia Anders',
      'Luma Health',
      'Product design',
      LeadStage.newLead,
      null,
      _day(6, 24, 7),
    ),
    _lead(
      4,
      'Elias Torres',
      'Form & Field',
      'Portfolio build',
      LeadStage.followUp,
      null,
      _day(6, 22),
      _day(6, 23),
    ),
    _lead(
      5,
      'Leo Martin',
      'Martin & Fils',
      'Landing page',
      LeadStage.newLead,
      600,
      _day(6, 19),
    ),
    _lead(
      6,
      'Hana Sato',
      'Sato Ceramics',
      'Online store',
      LeadStage.newLead,
      1400,
      _day(6, 15),
    ),
    _lead(
      7,
      'Marc Dubois',
      'Dubois Immo',
      'Listing website',
      LeadStage.newLead,
      1800,
      _day(6, 11),
    ),
    _lead(
      8,
      'Aya Mansouri',
      'Mansouri Events',
      'Event branding',
      LeadStage.contacted,
      900,
      _day(6, 8),
    ),
    _lead(
      9,
      'Peter Walsh',
      'Walsh Roofing',
      'SEO setup',
      LeadStage.contacted,
      450,
      _day(6, 5),
    ),
    _lead(
      10,
      'Ines Costa',
      'Costa Yoga',
      'Booking app',
      LeadStage.contacted,
      2100,
      _day(6, 3),
    ),
    _lead(
      11,
      'Samir Kaci',
      'Kaci Auto',
      'Inventory dashboard',
      LeadStage.qualified,
      1650,
      _day(5, 28),
    ),
    _lead(
      12,
      'Eva Lindqvist',
      'Lindqvist AB',
      'Design system',
      LeadStage.qualified,
      1200,
      _day(5, 20),
    ),
  ];

  static List<Contact> get _clients => [
    _client(1, 'Amine Haddad', 'Atlas Foods'),
    _client(2, 'Lina Berg', 'Bergline'),
    _client(3, 'Omar Said', 'Cedar Labs'),
    _client(4, 'Nora Whitman', 'Whitman Legal'),
    _client(5, 'Karim Belkacem', 'Sahara Tours'),
    _client(6, 'Julia Novak', 'Novak Interiors'),
    _client(7, 'David Okafor', 'Okafor Fitness'),
    _client(8, 'Yasmine Cherif', 'Olive Press'),
  ];

  /// All seed dates are in 2026.
  static DateTime _day(int month, int day, [int hour = 0, int minute = 0]) =>
      DateTime(2026, month, day, hour, minute);

  static int _cents(int dollars) => dollars * 100;

  static String _twoDigits(int n) => n.toString().padLeft(2, '0');

  /// `maya.chen@example.com`
  static String _email(String name) =>
      '${name.toLowerCase().replaceAll(' ', '.')}@example.com';

  /// 555-01xx numbers are reserved for fiction.
  static String _phone(int n) => '+1 555 010 01${_twoDigits(n)}';

  static Contact _lead(
    int n,
    String name,
    String company,
    String service,
    LeadStage stage,
    int? budget,
    DateTime createdAt, [
    DateTime? updatedAt,
  ]) => Contact(
    id: 'l${_twoDigits(n)}',
    type: ContactType.lead,
    name: name,
    company: company,
    service: service,
    stage: stage,
    budgetCents: budget == null ? null : _cents(budget),
    email: _email(name),
    phone: _phone(n),
    createdAt: createdAt,
    updatedAt: updatedAt ?? createdAt,
  );

  static Contact _client(int n, String name, String company) => Contact(
    id: 'c${_twoDigits(n)}',
    type: ContactType.client,
    name: name,
    company: company,
    email: _email(name),
    phone: _phone(20 + n),
    createdAt: _day(1, 5),
    updatedAt: _day(1, 5),
  );

  static Project _project(
    String id,
    String contactId,
    String title,
    int price,
    DateTime deadline, [
    ProjectStatus status = ProjectStatus.delivered,
  ]) => Project(
    id: id,
    contactId: contactId,
    title: title,
    agreedPriceCents: _cents(price),
    status: status,
    deadline: deadline,
    createdAt: _day(1, 5),
  );

  /// A sent quote with a single line worth the whole total.
  static Quote _quote(String id, String contactId, String title, int total) =>
      Quote(
        id: id,
        contactId: contactId,
        title: title,
        issueDate: _day(6, 18),
        validUntil: _day(7, 2),
        status: QuoteStatus.sent,
        items: [
          LineItem(
            id: '$id-1',
            name: title,
            quantity: 1,
            unitPriceCents: _cents(total),
          ),
        ],
      );

  static Payment _payment(
    int n,
    String projectId,
    int amount,
    DateTime date,
    PaymentMethod method,
  ) => Payment(
    id: 'pay${_twoDigits(n)}',
    projectId: projectId,
    amountCents: _cents(amount),
    date: date,
    method: method,
  );
}

Future<void> seedDemoData(AppRepositories repositories) async {
  final offset = AppClock.today.difference(DateTime(2026, 6, 24));
  DateTime shift(DateTime date) => date.add(offset);

  for (final contact in SeedData.contacts) {
    await repositories.contacts.save(
      contact.copyWith(
        createdAt: shift(contact.createdAt),
        updatedAt: shift(contact.updatedAt),
      ),
    );
  }
  for (final followUp in SeedData.followUps) {
    await repositories.followUps.save(
      followUp.copyWith(
        dueDate: shift(followUp.dueDate),
        completedAt: followUp.completedAt == null
            ? null
            : shift(followUp.completedAt!),
      ),
    );
  }
  for (final quote in SeedData.quotes) {
    await repositories.quotes.save(
      quote.copyWith(
        issueDate: shift(quote.issueDate),
        validUntil: shift(quote.validUntil),
      ),
    );
  }
  for (final project in SeedData.projects) {
    await repositories.projects.save(
      project.copyWith(
        createdAt: shift(project.createdAt),
        deadline: project.deadline == null ? null : shift(project.deadline!),
      ),
    );
  }
  for (final payment in SeedData.payments) {
    await repositories.payments.save(
      payment.copyWith(date: shift(payment.date)),
    );
  }
}
