import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/clock.dart';
import '../../../core/ids.dart';
import '../../../domain/calculations.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';

enum PaymentFilter { all, unpaid, paid }

class PaymentsState {
  const PaymentsState({
    required this.invoices,
    required this.payments,
    required this.filter,
  });

  final List<Invoice> invoices;
  final List<Payment> payments;
  final PaymentFilter filter;

  List<Invoice> get openInvoices =>
      invoices.where((invoice) => invoice.remainingCents > 0).toList();

  int get outstandingCents =>
      openInvoices.fold(0, (sum, invoice) => sum + invoice.remainingCents);

  int get collectedCents => collectedInMonth(payments, AppClock.today);

  int get pendingCents => openInvoices
      .where((invoice) => !invoice.isOverdue(AppClock.today))
      .fold(0, (sum, invoice) => sum + invoice.remainingCents);

  int get overdueCents => openInvoices
      .where((invoice) => invoice.isOverdue(AppClock.today))
      .fold(0, (sum, invoice) => sum + invoice.remainingCents);

  List<int> get cashFlowCents => [
    for (var back = 5; back >= 0; back--)
      collectedInMonth(
        payments,
        DateTime(AppClock.today.year, AppClock.today.month - back),
      ),
  ];

  List<Invoice> get visibleInvoices => switch (filter) {
    PaymentFilter.all => orderedInvoices(invoices),
    PaymentFilter.unpaid => orderedInvoices(
      invoices.where((invoice) => invoice.remainingCents > 0),
    ),
    PaymentFilter.paid => orderedInvoices(
      invoices.where((invoice) => invoice.remainingCents == 0),
    ),
  };

  List<Invoice> orderedInvoices(Iterable<Invoice> source) {
    final open = source.where((invoice) => invoice.remainingCents > 0).toList();
    final paid = source
        .where((invoice) => invoice.remainingCents == 0)
        .toList();
    DateTime lastPayment(Invoice invoice) {
      final dates = payments
          .where((payment) => payment.projectId == invoice.project.id)
          .map((payment) => payment.date);
      if (dates.isEmpty) {
        return DateTime.fromMillisecondsSinceEpoch(0);
      }
      return dates.reduce(
        (latest, date) => date.isAfter(latest) ? date : latest,
      );
    }

    paid.sort((a, b) => lastPayment(b).compareTo(lastPayment(a)));
    return [...open, ...paid];
  }
}

class PaymentsCubit extends Cubit<PaymentsState> {
  PaymentsCubit({
    required this.projects,
    required this.contacts,
    required this.payments,
  }) : super(
         const PaymentsState(
           invoices: [],
           payments: [],
           filter: PaymentFilter.all,
         ),
       ) {
    _subs = [
      projects.changes.listen((_) => load()),
      contacts.changes.listen((_) => load()),
      payments.changes.listen((_) => load()),
    ];
    load();
  }

  final Repository<Project> projects;
  final Repository<Contact> contacts;
  final Repository<Payment> payments;
  late final List<StreamSubscription<void>> _subs;

  Future<void> load() async {
    final projects = await this.projects.getAll();
    final contacts = await this.contacts.getAll();
    final payments = await this.payments.getAll();
    if (isClosed) return;
    final invoices = buildInvoices(projects, contacts, payments);
    emit(
      PaymentsState(
        invoices: invoices,
        payments: payments,
        filter: state.filter,
      ),
    );
  }

  void setFilter(PaymentFilter filter) {
    emit(
      PaymentsState(
        invoices: state.invoices,
        payments: state.payments,
        filter: filter,
      ),
    );
  }

  Future<void> recordPayment({
    required String projectId,
    required int amountCents,
    required DateTime date,
    required PaymentMethod method,
    String? note,
  }) async {
    await payments.save(
      Payment(
        id: newId(),
        projectId: projectId,
        amountCents: amountCents,
        date: date,
        method: method,
        note: note,
      ),
    );
  }

  @override
  Future<void> close() async {
    for (final sub in _subs) {
      await sub.cancel();
    }
    await super.close();
  }
}
