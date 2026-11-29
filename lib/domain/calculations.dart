/// The only place money rules live.
library;

import 'models.dart';

/// An "invoice" row in the UI is a project plus what has been paid on it.
class Invoice {
  const Invoice({
    required this.project,
    required this.contact,
    required this.paidCents,
  });
  final Project project;
  final Contact contact;
  final int paidCents;
  int get totalCents => project.agreedPriceCents;
  int get remainingCents =>
      paidCents >= totalCents ? 0 : totalCents - paidCents;
  PaymentStatus get status => paidCents <= 0
      ? PaymentStatus.unpaid
      : remainingCents == 0
      ? PaymentStatus.paid
      : PaymentStatus.partiallyPaid;
  bool isOverdue(DateTime today) =>
      remainingCents > 0 && (project.deadline?.isBefore(today) ?? false);
}

List<Invoice> buildInvoices(
  List<Project> projects,
  List<Contact> contacts,
  List<Payment> payments,
) {
  final byId = {for (final c in contacts) c.id: c};
  final paid = <String, int>{};
  for (final p in payments) {
    paid[p.projectId] = (paid[p.projectId] ?? 0) + p.amountCents;
  }
  return [
    for (final pr in projects)
      if (pr.status != ProjectStatus.cancelled && byId[pr.contactId] != null)
        Invoice(
          project: pr,
          contact: byId[pr.contactId]!,
          paidCents: paid[pr.id] ?? 0,
        ),
  ];
}

int collectedInMonth(List<Payment> payments, DateTime month) => payments
    .where((p) => p.date.year == month.year && p.date.month == month.month)
    .fold(0, (sum, p) => sum + p.amountCents);

String? validatePayment(int? amountCents, int remainingCents) {
  if (amountCents == null || amountCents <= 0) {
    return 'Enter an amount above zero';
  }
  if (amountCents > remainingCents) {
    return 'Amount exceeds the outstanding balance';
  }
  return null;
}
