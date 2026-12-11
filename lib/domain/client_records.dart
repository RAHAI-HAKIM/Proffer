import 'models.dart';

/// A lead becoming a client, the same way everywhere: the type changes,
/// the lead-only stage and planned status are cleared, the rest is kept.
/// Built in full because `copyWith` cannot clear fields.
Contact promoteToClient(Contact lead, DateTime now) => Contact(
  id: lead.id,
  type: ContactType.client,
  name: lead.name,
  company: lead.company,
  email: lead.email,
  phone: lead.phone,
  service: lead.service,
  budgetCents: lead.budgetCents,
  notes: lead.notes,
  createdAt: lead.createdAt,
  updatedAt: now,
);

/// A client's first project, as "Add client" and "Convert to client" make
/// it. Null without a title or a price, as when adding a client.
Project? clientProject({
  required String id,
  required String contactId,
  required String? title,
  required int? agreedPriceCents,
  required ProjectStatus status,
  required DateTime createdAt,
  DateTime? deadline,
}) {
  final name = title?.trim() ?? '';
  if (name.isEmpty || agreedPriceCents == null) return null;
  return Project(
    id: id,
    contactId: contactId,
    title: name,
    agreedPriceCents: agreedPriceCents,
    status: status,
    createdAt: createdAt,
    deadline: deadline,
  );
}
