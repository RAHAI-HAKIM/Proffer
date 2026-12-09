import 'entity.dart';

abstract interface class Repository<T extends Entity> {
  Stream<void> get changes; // fires after save and delete
  Future<List<T>> getAll();
  Future<T?> getById(String id);
  Future<void> save(T item); // insert or replace by id
  Future<void> delete(String id);
}

abstract interface class ClearableRepository {
  Future<void> clear();
}
