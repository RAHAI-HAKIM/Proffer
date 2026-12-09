import 'models.dart';

class QuoteAcceptance {
  const QuoteAcceptance({
    required this.quote,
    required this.contact,
    required this.project,
  });

  final Quote quote;
  final Contact contact;
  final Project? project;
}

QuoteAcceptance acceptQuote({
  required Quote quote,
  required Contact contact,
  required Iterable<Project> existingProjects,
  required String projectId,
  required DateTime createdAt,
}) {
  if (quote.status != QuoteStatus.sent &&
      quote.status != QuoteStatus.accepted) {
    throw StateError('Only sent quotations can be accepted');
  }

  Project? existingProject;
  for (final project in existingProjects) {
    if (project.quoteId == quote.id) {
      existingProject = project;
      break;
    }
  }

  final updatedContact = contact.type == ContactType.lead
      ? Contact(
          id: contact.id,
          type: ContactType.client,
          name: contact.name,
          createdAt: contact.createdAt,
          updatedAt: createdAt,
          company: contact.company,
          email: contact.email,
          phone: contact.phone,
          service: contact.service,
          budgetCents: contact.budgetCents,
          notes: contact.notes,
        )
      : contact;

  return QuoteAcceptance(
    quote: quote.copyWith(status: QuoteStatus.accepted),
    contact: updatedContact,
    project: existingProject == null
        ? Project(
            id: projectId,
            contactId: contact.id,
            title: quote.title,
            agreedPriceCents: quote.totalCents,
            status: ProjectStatus.current,
            createdAt: createdAt,
            deadline: quote.validUntil,
            quoteId: quote.id,
          )
        : null,
  );
}
