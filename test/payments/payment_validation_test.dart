import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/core/clock.dart';
import 'package:proffer/data/in_memory_repository.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:proffer/domain/calculations.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/payments/cubit/payments_cubit.dart';

void main() {
  test('partial payment is accepted', () {
    expect(validatePayment(62500, 125000), isNull);
  });

  test('full payment is accepted', () {
    expect(validatePayment(125000, 125000), isNull);
  });

  test('overpayment is rejected', () {
    expect(
      validatePayment(125001, 125000),
      'Amount exceeds the outstanding balance',
    );
  });

  test(
    'recording 625 dollars leaves 625 remaining and 3025 outstanding',
    () async {
      final projects = InMemoryRepository<Project>(SeedData.projects);
      final contacts = InMemoryRepository<Contact>(SeedData.contacts);
      final payments = InMemoryRepository<Payment>(SeedData.payments);
      final cubit = PaymentsCubit(
        projects: projects,
        contacts: contacts,
        payments: payments,
      );
      await cubit.load();

      await cubit.recordPayment(
        projectId: 'p01',
        amountCents: 62500,
        date: AppClock.today,
        method: PaymentMethod.bankTransfer,
      );
      await cubit.load();

      expect(cubit.state.outstandingCents, 302500);
      final website = cubit.state.invoices.firstWhere(
        (invoice) => invoice.project.id == 'p01',
      );
      expect(website.remainingCents, 62500);
    },
  );
}
