import 'package:application/features/history/domain/entities/history_item.dart';

/// Abstract contract for history persistence operations.
///
/// Defined in the domain layer so that the presentation layer can depend
/// on this interface without knowing whether the backing store is Hive,
/// SQLite, or an in-memory stub. The concrete implementation lives in the
/// data layer.
abstract class HistoryRepository {
  /// Returns every persisted [HistoryItem], sorted by [HistoryItem.createdAt]
  /// descending (newest first).
  Future<List<HistoryItem>> getAll();

  /// Returns the [HistoryItem] with the given [id], or `null` if no such
  /// item exists.
  Future<HistoryItem?> getById(String id);

  /// Persists [item] to the store.
  ///
  /// If an item with the same [HistoryItem.id] already exists it is
  /// overwritten (upsert semantics).
  Future<void> save(HistoryItem item);

  /// Removes the item with the given [id] from the store.
  ///
  /// Does nothing if no item with that [id] exists.
  Future<void> delete(String id);

  /// Emits the full list of history items (newest first) whenever the
  /// underlying data changes.
  ///
  /// The stream should emit an initial value immediately upon subscription
  /// so that listeners always have the current state.
  Stream<List<HistoryItem>> watchAll();
}
