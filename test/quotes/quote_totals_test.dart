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

  test('editing an existing draft updates the same quote', () async {
    final repository = InMemoryRepository<Quote>();
    final original = Quote(
      id: 'existing-draft',
      contactId: 'l01',
      title: 'Original proposal',
      issueDate: DateTime(2026, 6, 24),
      validUntil: DateTime(2026, 7, 8),
      items: const [
        LineItem(
          id: 'item-1',
          name: 'Design',
          quantity: 1,
          unitPriceCents: 10000,
        ),
      ],
    );
    await repository.save(original);
    final cubit = QuoteEditorCubit(repository, quote: original);
    cubit.setTitle('Updated proposal');
    final saved = await cubit.saveDraft();

    expect(saved.id, original.id);
    expect(saved.title, 'Updated proposal');
    expect((await repository.getAll()).single.id, original.id);
    expect((await repository.getAll()).single.title, 'Updated proposal');
  });
}
