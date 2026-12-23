/// The app's records. Money fields are `int` cents.
///
/// In every `copyWith`, a null argument keeps the current value.
library;

import 'entity.dart';

enum ContactType { lead, client }

enum LeadStage { newLead, contacted, qualified, followUp }

enum ProjectStatus {
  inProgress,
  delivered,
  completed,
  cancelled;

  static const activeValues = [inProgress, delivered, completed];
}

enum QuoteStatus { draft, sent, accepted, rejected }

enum PaymentStatus { unpaid, partiallyPaid, paid }

enum PaymentMethod { bankTransfer, cash, card, other }

class Contact implements Entity {
  const Contact({
    required this.id,
    required this.type,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.company,
    this.email,
    this.phone,
    this.service,
    this.budgetCents,
    this.stage,
    this.plannedStatus,
    this.notes,
  });
  @override
  final String id;
  final ContactType type;
  final String name;
  final DateTime createdAt, updatedAt;
  final String? company, email, phone, service, notes;
  final int? budgetCents;
  final LeadStage? stage; // leads only
  final ProjectStatus? plannedStatus; // leads only
  String get displayCompany => company ?? name;

  Contact copyWith({
    ContactType? type,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? company,
    String? email,
    String? phone,
    String? service,
    String? notes,
    int? budgetCents,
    LeadStage? stage,
    ProjectStatus? plannedStatus,
  }) => Contact(
    id: id,
    type: type ?? this.type,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    company: company ?? this.company,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    service: service ?? this.service,
    notes: notes ?? this.notes,
    budgetCents: budgetCents ?? this.budgetCents,
    stage: stage ?? this.stage,
    plannedStatus: plannedStatus ?? this.plannedStatus,
  );
}

class FollowUp implements Entity {
  const FollowUp({
    required this.id,
    required this.contactId,
    required this.dueDate,
    this.note,
    this.completedAt,
  });
  @override
  final String id;
  final String contactId;
  final DateTime dueDate; // date only
  final String? note;
  final DateTime? completedAt;
  bool get isDone => completedAt != null;
  bool isOverdue(DateTime today) => !isDone && dueDate.isBefore(today);
  bool isDueToday(DateTime today) => !isDone && dueDate == today;

  FollowUp copyWith({
    String? contactId,
    DateTime? dueDate,
    String? note,
    DateTime? completedAt,
  }) => FollowUp(
    id: id,
    contactId: contactId ?? this.contactId,
    dueDate: dueDate ?? this.dueDate,
    note: note ?? this.note,
    completedAt: completedAt ?? this.completedAt,
  );
}

class Project implements Entity {
  const Project({
    required this.id,
    required this.contactId,
    required this.title,
    required this.agreedPriceCents,
    required this.status,
    required this.createdAt,
    this.deadline,
    this.quoteId,
  });
  @override
  final String id;
  final String contactId, title;
  final int agreedPriceCents;
  final ProjectStatus status;
  final DateTime createdAt;
  final DateTime? deadline;
  final String? quoteId;

  Project copyWith({
    String? contactId,
    String? title,
    int? agreedPriceCents,
    ProjectStatus? status,
    DateTime? createdAt,
    DateTime? deadline,
    String? quoteId,
  }) => Project(
    id: id,
    contactId: contactId ?? this.contactId,
    title: title ?? this.title,
    agreedPriceCents: agreedPriceCents ?? this.agreedPriceCents,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    deadline: deadline ?? this.deadline,
    quoteId: quoteId ?? this.quoteId,
  );
}

class LineItem {
  const LineItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unitPriceCents,
  });
  final String id, name;
  final int quantity, unitPriceCents;
  int get totalCents => quantity * unitPriceCents;
}

class Quote implements Entity {
  const Quote({
    required this.id,
    required this.contactId,
    required this.title,
    required this.issueDate,
    required this.validUntil,
    required this.items,
    this.discountCents = 0,
    this.status = QuoteStatus.draft,
  });
  @override
  final String id;
  final String contactId, title;
  final DateTime issueDate, validUntil;
  final List<LineItem> items;
  final int discountCents;
  final QuoteStatus status;
  int get subtotalCents => items.fold(0, (sum, i) => sum + i.totalCents);
  int get totalCents => (subtotalCents - discountCents).clamp(0, subtotalCents);

  Quote copyWith({
    String? contactId,
    String? title,
    DateTime? issueDate,
    DateTime? validUntil,
    List<LineItem>? items,
    int? discountCents,
    QuoteStatus? status,
  }) => Quote(
    id: id,
    contactId: contactId ?? this.contactId,
    title: title ?? this.title,
    issueDate: issueDate ?? this.issueDate,
    validUntil: validUntil ?? this.validUntil,
    items: items ?? this.items,
    discountCents: discountCents ?? this.discountCents,
    status: status ?? this.status,
  );
}

class Payment implements Entity {
  const Payment({
    required this.id,
    required this.projectId,
    required this.amountCents,
    required this.date,
    required this.method,
    this.note,
  });
  @override
  final String id;
  final String projectId;
  final int amountCents;
  final DateTime date;
  final PaymentMethod method;
  final String? note;

  Payment copyWith({
    String? projectId,
    int? amountCents,
    DateTime? date,
    PaymentMethod? method,
    String? note,
  }) => Payment(
    id: id,
    projectId: projectId ?? this.projectId,
    amountCents: amountCents ?? this.amountCents,
    date: date ?? this.date,
    method: method ?? this.method,
    note: note ?? this.note,
  );
}
