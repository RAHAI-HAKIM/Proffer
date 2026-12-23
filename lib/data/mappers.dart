import '../domain/models.dart';

Map<String, Object?> contactToMap(Contact contact) => {
  'id': contact.id,
  'type': contact.type.name,
  'name': contact.name,
  'company': contact.company,
  'email': contact.email,
  'phone': contact.phone,
  'service': contact.service,
  'budget_cents': contact.budgetCents,
  'stage': contact.stage?.name,
  'planned_status': contact.plannedStatus?.name,
  'notes': contact.notes,
  'created_at': contact.createdAt.toIso8601String(),
  'updated_at': contact.updatedAt.toIso8601String(),
};

Contact contactFromMap(Map<String, Object?> map) => Contact(
  id: map['id']! as String,
  type: ContactType.values.byName(map['type']! as String),
  name: map['name']! as String,
  company: map['company'] as String?,
  email: map['email'] as String?,
  phone: map['phone'] as String?,
  service: map['service'] as String?,
  budgetCents: map['budget_cents'] as int?,
  stage: _enumOrNull(LeadStage.values, map['stage']),
  plannedStatus: _projectStatusOrNull(map['planned_status']),
  notes: map['notes'] as String?,
  createdAt: DateTime.parse(map['created_at']! as String),
  updatedAt: DateTime.parse(map['updated_at']! as String),
);

Map<String, Object?> followUpToMap(FollowUp followUp) => {
  'id': followUp.id,
  'contact_id': followUp.contactId,
  'due_date': followUp.dueDate.toIso8601String(),
  'note': followUp.note,
  'completed_at': followUp.completedAt?.toIso8601String(),
};

FollowUp followUpFromMap(Map<String, Object?> map) => FollowUp(
  id: map['id']! as String,
  contactId: map['contact_id']! as String,
  dueDate: DateTime.parse(map['due_date']! as String),
  note: map['note'] as String?,
  completedAt: _dateOrNull(map['completed_at']),
);

Map<String, Object?> projectToMap(Project project) => {
  'id': project.id,
  'contact_id': project.contactId,
  'quote_id': project.quoteId,
  'title': project.title,
  'agreed_price_cents': project.agreedPriceCents,
  'status': project.status.name,
  'deadline': project.deadline?.toIso8601String(),
  'created_at': project.createdAt.toIso8601String(),
};

Project projectFromMap(Map<String, Object?> map) => Project(
  id: map['id']! as String,
  contactId: map['contact_id']! as String,
  quoteId: map['quote_id'] as String?,
  title: map['title']! as String,
  agreedPriceCents: map['agreed_price_cents']! as int,
  status: projectStatusFromName(map['status']! as String),
  deadline: _dateOrNull(map['deadline']),
  createdAt: DateTime.parse(map['created_at']! as String),
);

Map<String, Object?> lineItemToMap(LineItem item) => {
  'id': item.id,
  'name': item.name,
  'quantity': item.quantity,
  'unit_price_cents': item.unitPriceCents,
};

LineItem lineItemFromMap(Map<String, Object?> map) => LineItem(
  id: map['id']! as String,
  name: map['name']! as String,
  quantity: map['quantity']! as int,
  unitPriceCents: map['unit_price_cents']! as int,
);

Map<String, Object?> quoteToMap(Quote quote) => {
  'id': quote.id,
  'contact_id': quote.contactId,
  'title': quote.title,
  'issue_date': quote.issueDate.toIso8601String(),
  'valid_until': quote.validUntil.toIso8601String(),
  'discount_cents': quote.discountCents,
  'status': quote.status.name,
  'items': quote.items.map(lineItemToMap).toList(),
};

Quote quoteFromMap(Map<String, Object?> map) => Quote(
  id: map['id']! as String,
  contactId: map['contact_id']! as String,
  title: map['title']! as String,
  issueDate: DateTime.parse(map['issue_date']! as String),
  validUntil: DateTime.parse(map['valid_until']! as String),
  discountCents: map['discount_cents']! as int,
  status: QuoteStatus.values.byName(map['status']! as String),
  items: ((map['items'] as List<Object?>?) ?? const [])
      .map((item) => lineItemFromMap(Map<String, Object?>.from(item! as Map)))
      .toList(),
);

Map<String, Object?> paymentToMap(Payment payment) => {
  'id': payment.id,
  'project_id': payment.projectId,
  'amount_cents': payment.amountCents,
  'date': payment.date.toIso8601String(),
  'method': payment.method.name,
  'note': payment.note,
};

Payment paymentFromMap(Map<String, Object?> map) => Payment(
  id: map['id']! as String,
  projectId: map['project_id']! as String,
  amountCents: map['amount_cents']! as int,
  date: DateTime.parse(map['date']! as String),
  method: PaymentMethod.values.byName(map['method']! as String),
  note: map['note'] as String?,
);

DateTime? _dateOrNull(Object? value) =>
    value == null ? null : DateTime.parse(value as String);

T? _enumOrNull<T extends Enum>(List<T> values, Object? name) {
  if (name == null) return null;
  return values.byName(name as String);
}

ProjectStatus projectStatusFromName(String name) => switch (name) {
  'current' || 'complicated' => ProjectStatus.inProgress,
  _ => ProjectStatus.values.byName(name),
};

ProjectStatus? _projectStatusOrNull(Object? name) =>
    name == null ? null : projectStatusFromName(name as String);
