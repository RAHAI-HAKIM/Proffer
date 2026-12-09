import 'dart:async';

import '../domain/entity.dart';
import '../domain/repository.dart';

/// Keeps records in memory, in the order they were first saved.
class InMemoryRepository<T extends Entity>
    implements Repository<T>, ClearableRepository {
  InMemoryRepository([Iterable<T> seed = const []]) {
    for (final item in seed) {
      _items[item.id] = item;
    }
  }
  final _items = <String, T>{};
  final _changes = StreamController<void>.broadcast();
  @override
  Stream<void> get changes => _changes.stream;
  @override
  Future<List<T>> getAll() async => List.unmodifiable(_items.values);
  @override
  Future<T?> getById(String id) async => _items[id];
  @override
  Future<void> save(T item) async {
    _items[item.id] = item;
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    if (_items.remove(id) != null) _changes.add(null);
  }

  @override
  Future<void> clear() async {
    if (_items.isEmpty) return;
    _items.clear();
    _changes.add(null);
  }
}
