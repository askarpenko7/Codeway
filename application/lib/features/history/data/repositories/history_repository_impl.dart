import 'dart:async';

import 'package:hive/hive.dart';

import 'package:application/features/history/data/mappers/history_item_mapper.dart';
import 'package:application/features/history/data/models/history_item_model.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';

/// Hive-backed implementation of [HistoryRepository].
///
/// Stores [HistoryItemModel] instances keyed by their UUID [HistoryItem.id].
/// All public methods convert between the domain entity and the Hive model
/// via [HistoryItemMapper].
class HistoryRepositoryImpl implements HistoryRepository {
  /// Creates a [HistoryRepositoryImpl] backed by the given Hive [box].
  ///
  /// The box must already be open and its type adapters
  /// ([HistoryItemModelAdapter], [ProcessingTypeAdapter]) must be registered
  /// before this constructor is called.
  HistoryRepositoryImpl(this._box);

  final Box<HistoryItemModel> _box;

  // ---------------------------------------------------------------------------
  // Read
  // ---------------------------------------------------------------------------

  @override
  Future<List<HistoryItem>> getAll() async {
    final models = _box.values.toList();
    final entities = models.map(HistoryItemMapper.toEntity).toList();
    entities.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entities;
  }

  @override
  Future<HistoryItem?> getById(String id) async {
    final model = _box.get(id);
    if (model == null) return null;
    return HistoryItemMapper.toEntity(model);
  }

  // ---------------------------------------------------------------------------
  // Write
  // ---------------------------------------------------------------------------

  @override
  Future<void> save(HistoryItem item) async {
    final model = HistoryItemMapper.toModel(item);
    await _box.put(item.id, model);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  // ---------------------------------------------------------------------------
  // Watch
  // ---------------------------------------------------------------------------

  @override
  Stream<List<HistoryItem>> watchAll() {
    // Seed the stream with the current state, then emit on every change.
    final controller = StreamController<List<HistoryItem>>();

    // Emit the current snapshot immediately when a listener subscribes.
    controller.onListen = () async {
      controller.add(await getAll());
    };

    final subscription = _box.watch().listen((_) async {
      if (!controller.isClosed) {
        controller.add(await getAll());
      }
    });

    controller.onCancel = () {
      subscription.cancel();
      controller.close();
    };

    return controller.stream;
  }
}
