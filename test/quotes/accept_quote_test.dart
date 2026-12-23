import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/domain/accept_quote.dart';
import 'package:proffer/domain/models.dart';

void main() {
  test('accepting a sent quote creates one project and converts its lead', () {
    final lead = Contact(
      id: 'l02',
      type: ContactType.lead,
      name: 'Jonas Klein',
      createdAt: DateTime(2026, 6, 9),
      updatedAt: DateTime(2026, 6, 24),
      stage: LeadStage.qualified,
      plannedStatus: ProjectStatus.inProgress,
      email: 'jonas@example.com',
    );
    final quote = Quote(
      id: 'q01',
      contactId: lead.id,
      title: 'Brand identity proposal',
      issueDate: DateTime(2026, 6, 18),
      validUntil: DateTime(2026, 7, 2),
      items: const [
        LineItem(
          id: 'item-1',
          name: 'Brand identity',
          quantity: 1,
          unitPriceCents: 240000,
        ),
      ],
      status: QuoteStatus.sent,
    );
    final accepted = acceptQuote(
      quote: quote,
      contact: lead,
      existingProjects: const [],
      projectId: 'project-1',
      createdAt: DateTime(2026, 6, 24),
    );

    expect(accepted.quote.status, QuoteStatus.accepted);
    expect(accepted.contact.type, ContactType.client);
    expect(accepted.contact.stage, isNull);
    expect(accepted.contact.plannedStatus, isNull);
    expect(accepted.contact.email, lead.email);
    expect(accepted.project, isNotNull);
    expect(accepted.project!.quoteId, quote.id);
    expect(accepted.project!.contactId, lead.id);
    expect(accepted.project!.title, quote.title);
    expect(accepted.project!.agreedPriceCents, 240000);
    expect(accepted.project!.deadline, quote.validUntil);
  });

  test('accepting the same quote again does not create another project', () {
    final contact = Contact(
      id: 'l02',
      type: ContactType.client,
      name: 'Jonas Klein',
      createdAt: DateTime(2026, 6, 9),
      updatedAt: DateTime(2026, 6, 24),
    );
    final quote = Quote(
      id: 'q01',
      contactId: contact.id,
      title: 'Brand identity proposal',
      issueDate: DateTime(2026, 6, 18),
      validUntil: DateTime(2026, 7, 2),
      items: const [],
      status: QuoteStatus.accepted,
    );
    final existing = Project(
      id: 'project-1',
      contactId: contact.id,
      title: quote.title,
      agreedPriceCents: quote.totalCents,
      status: ProjectStatus.inProgress,
      createdAt: DateTime(2026, 6, 24),
      deadline: quote.validUntil,
      quoteId: quote.id,
    );

    final accepted = acceptQuote(
      quote: quote,
      contact: contact,
      existingProjects: [existing],
      projectId: 'project-2',
      createdAt: DateTime(2026, 6, 24),
    );

    expect(accepted.project, isNull);
  });
}
