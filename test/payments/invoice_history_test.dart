import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/data/in_memory_repository.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/payments/cubit/invoice_cubit.dart';

void main() {
  test(
    'invoice history reflects new payments and recalculates balance',
    () async {
      final projects = InMemoryRepository<Project>(SeedData.projects);
      final contacts = InMemoryRepository<Contact>(SeedData.contacts);
      final payments = InMemoryRepository<Payment>(SeedData.payments);
      final cubit = InvoiceCubit(
        projectId: 'p01',
        projects: projects,
        contacts: contacts,
        payments: payments,
      );

      await cubit.load();
      expect(cubit.state.invoice?.paidCents, 125000);
      expect(cubit.state.invoice?.remainingCents, 125000);
      expect(cubit.state.payments, hasLength(1));

      await payments.save(
        Payment(
          id: 'pay-new',
          projectId: 'p01',
          amountCents: 62500,
          date: DateTime(2026, 6, 24),
          method: PaymentMethod.cash,
        ),
      );
      await cubit.load();

      expect(cubit.state.invoice?.paidCents, 187500);
      expect(cubit.state.invoice?.remainingCents, 62500);
      expect(cubit.state.payments, hasLength(2));
      await cubit.close();
    },
  );

  test('deleting a payment restores the invoice balance', () async {
    final projects = InMemoryRepository<Project>(SeedData.projects);
    final contacts = InMemoryRepository<Contact>(SeedData.contacts);
    final payments = InMemoryRepository<Payment>(SeedData.payments);
    final cubit = InvoiceCubit(
      projectId: 'p01',
      projects: projects,
      contacts: contacts,
      payments: payments,
    );

    await cubit.load();
    await cubit.deletePayment('pay01');
    await cubit.load();

    expect(cubit.state.invoice?.paidCents, 0);
    expect(cubit.state.invoice?.remainingCents, 250000);
    expect(cubit.state.payments, isEmpty);
    await cubit.close();
  });
}
