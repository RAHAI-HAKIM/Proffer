import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models.dart';
import '../../../domain/repository.dart';

enum QuoteFilter { drafts, sent, accepted }

class QuotesState {
  const QuotesState({
    required this.quotes,
    required this.contacts,
    required this.filter,
  });

  final List<Quote> quotes;
  final List<Contact> contacts;
  final QuoteFilter filter;

  int get draftCount =>
      quotes.where((quote) => quote.status == QuoteStatus.draft).length;
  int get sentCount =>
      quotes.where((quote) => quote.status == QuoteStatus.sent).length;
  int get acceptedCount =>
      quotes.where((quote) => quote.status == QuoteStatus.accepted).length;

  List<Quote> get visibleQuotes => quotes
      .where(
        (quote) => switch (filter) {
          QuoteFilter.drafts => quote.status == QuoteStatus.draft,
          QuoteFilter.sent => quote.status == QuoteStatus.sent,
          QuoteFilter.accepted => quote.status == QuoteStatus.accepted,
        },
      )
      .toList();

  Contact? contactFor(String id) {
    for (final contact in contacts) {
      if (contact.id == id) return contact;
    }
    return null;
  }
}

class QuotesCubit extends Cubit<QuotesState> {
  QuotesCubit({required this.quotes, required this.contacts})
    : super(
        const QuotesState(quotes: [], contacts: [], filter: QuoteFilter.drafts),
      ) {
    _subscriptions = [
      quotes.changes.listen((_) => load()),
      contacts.changes.listen((_) => load()),
    ];
    load();
  }

  final Repository<Quote> quotes;
  final Repository<Contact> contacts;
  late final List<StreamSubscription<void>> _subscriptions;

  Future<void> load() async {
    final quoteList = await quotes.getAll();
    final contactList = await contacts.getAll();
    if (isClosed) return;
    emit(
      QuotesState(
        quotes: quoteList,
        contacts: contactList,
        filter: state.filter,
      ),
    );
  }

  void setFilter(QuoteFilter filter) {
    emit(
      QuotesState(
        quotes: state.quotes,
        contacts: state.contacts,
        filter: filter,
      ),
    );
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await super.close();
  }
}
