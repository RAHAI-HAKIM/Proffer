import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/data/in_memory_repository.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/quotes/cubit/quote_editor_cubit.dart';

void main() {
  test('line item total uses quantity times unit price', () {
    const item = LineItem(
      id: 'line-1',
      name: 'Development handoff',
      quantity: 2,
      unitPriceCents: 50000,
    );

    expect(item.totalCents, 100000);
  });

  test(
    'demo quote starts at 2500 dollars and adding 500 raises it to 3000',
    () {
      final repository = InMemoryRepository<Quote>();
      final cubit = QuoteEditorCubit(repository);

      expect(cubit.state.subtotalCents, 250000);

      cubit.addItem(
        const LineItem(
          id: 'line-3',
          name: 'Development handoff',
          quantity: 1,
          unitPriceCents: 50000,
        ),
      );

      expect(cubit.state.subtotalCents, 300000);
      expect(cubit.state.totalCents, 300000);
    },
  );

  test('saving draft and marking sent persist the current quote', () async {
    final repository = InMemoryRepository<Quote>();
    final cubit = QuoteEditorCubit(repository);

    final draft = await cubit.saveDraft();
    expect(draft.status, QuoteStatus.draft);
    expect(draft.totalCents, 250000);

    final sent = await cubit.markSent();
    expect(sent.status, QuoteStatus.sent);
    expect(cubit.state.status, QuoteStatus.sent);
  });
}
