import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/calculations.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';

class InvoiceState {
  const InvoiceState({
    required this.invoice,
    required this.payments,
    required this.loaded,
  });

  final Invoice? invoice;
  final List<Payment> payments;
  final bool loaded;
}

class InvoiceCubit extends Cubit<InvoiceState> {
  InvoiceCubit({
    required this.projectId,
    required this.projects,
    required this.contacts,
    required this.payments,
  }) : super(const InvoiceState(invoice: null, payments: [], loaded: false)) {
    _subscriptions = [
      projects.changes.listen((_) => load()),
      contacts.changes.listen((_) => load()),
      payments.changes.listen((_) => load()),
    ];
    load();
  }

  final String projectId;
  final Repository<Project> projects;
  final Repository<Contact> contacts;
  final Repository<Payment> payments;
  late final List<StreamSubscription<void>> _subscriptions;

  Future<void> load() async {
    final project = await projects.getById(projectId);
    final allPayments = await payments.getAll();
    Contact? contact;
    if (project != null) {
      contact = await contacts.getById(project.contactId);
    }
    if (isClosed) return;
    final invoices = project == null || contact == null
        ? const <Invoice>[]
        : buildInvoices([project], [contact], allPayments);
    final history =
        allPayments.where((payment) => payment.projectId == projectId).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    emit(
      InvoiceState(
        invoice: invoices.isEmpty ? null : invoices.first,
        payments: history,
        loaded: true,
      ),
    );
  }

  Future<void> deletePayment(String paymentId) => payments.delete(paymentId);

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await super.close();
  }
}
