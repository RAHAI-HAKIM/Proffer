import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/clock.dart';
import '../../../core/ids.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';

class QuoteEditorState {
  const QuoteEditorState({
    required this.contactId,
    required this.title,
    required this.issueDate,
    required this.validUntil,
    required this.items,
    this.status = QuoteStatus.draft,
  });

  final String? contactId;
  final String title;
  final DateTime issueDate;
  final DateTime validUntil;
  final List<LineItem> items;
  final QuoteStatus status;

  int get subtotalCents => items.fold(0, (sum, item) => sum + item.totalCents);
  int get totalCents => subtotalCents;

  bool get canPreview =>
      contactId != null &&
      contactId!.isNotEmpty &&
      title.trim().isNotEmpty &&
      items.isNotEmpty;

  QuoteEditorState copyWith({
    String? contactId,
    String? title,
    DateTime? issueDate,
    DateTime? validUntil,
    List<LineItem>? items,
    QuoteStatus? status,
  }) => QuoteEditorState(
    contactId: contactId ?? this.contactId,
    title: title ?? this.title,
    issueDate: issueDate ?? this.issueDate,
    validUntil: validUntil ?? this.validUntil,
    items: items ?? this.items,
    status: status ?? this.status,
  );
}

class QuoteEditorCubit extends Cubit<QuoteEditorState> {
  QuoteEditorCubit(this._quotes, {Quote? quote, String? initialTitle})
    : super(
        quote == null
            ? QuoteEditorState(
                contactId: 'l01',
                title: initialTitle ?? 'Website redesign proposal',
                issueDate: AppClock.today,
                validUntil: AppClock.today.add(const Duration(days: 14)),
                items: [
                  LineItem(
                    id: newId(),
                    name: 'Discovery & strategy',
                    quantity: 1,
                    unitPriceCents: 65000,
                  ),
                  LineItem(
                    id: newId(),
                    name: 'UI design & prototype',
                    quantity: 1,
                    unitPriceCents: 185000,
                  ),
                ],
              )
            : QuoteEditorState(
                contactId: quote.contactId,
                title: quote.title,
                issueDate: quote.issueDate,
                validUntil: quote.validUntil,
                items: List<LineItem>.unmodifiable(quote.items),
                status: quote.status,
              ),
      ) {
    _quoteId = quote?.id ?? newId();
  }

  final Repository<Quote> _quotes;
  late final String _quoteId;

  void setContact(String contactId) =>
      emit(state.copyWith(contactId: contactId));

  void setTitle(String title) => emit(state.copyWith(title: title));

  void setIssueDate(DateTime date) => emit(state.copyWith(issueDate: date));

  void setValidUntil(DateTime date) => emit(state.copyWith(validUntil: date));

  void addItem(LineItem item) =>
      emit(state.copyWith(items: [...state.items, item]));

  void replaceItem(int index, LineItem item) {
    if (index < 0 || index >= state.items.length) return;
    final items = [...state.items];
    items[index] = item;
    emit(state.copyWith(items: items));
  }

  void removeItem(int index) {
    if (index < 0 || index >= state.items.length) return;
    final items = [...state.items]..removeAt(index);
    emit(state.copyWith(items: items));
  }

  Future<Quote> saveDraft() async {
    final quote = Quote(
      id: _quoteId,
      contactId: state.contactId ?? '',
      title: state.title.trim(),
      issueDate: state.issueDate,
      validUntil: state.validUntil,
      items: List<LineItem>.unmodifiable(state.items),
      status: QuoteStatus.draft,
    );
    await _quotes.save(quote);
    emit(state.copyWith(status: QuoteStatus.draft));
    return quote;
  }

  Future<Quote> markSent() async {
    final quote = Quote(
      id: _quoteId,
      contactId: state.contactId ?? '',
      title: state.title.trim(),
      issueDate: state.issueDate,
      validUntil: state.validUntil,
      items: List<LineItem>.unmodifiable(state.items),
      status: QuoteStatus.sent,
    );
    await _quotes.save(quote);
    emit(state.copyWith(status: QuoteStatus.sent));
    return quote;
  }
}
