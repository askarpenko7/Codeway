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
///
/// Uses a single shared broadcast [StreamController] for [watchAll] so that
/// multiple subscribers (or sequential subscribe/cancel cycles) never encounter
/// a closed controller. The box watcher is set up lazily on the first
/// subscriber and torn down when the last subscriber cancels.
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

  /// The single shared broadcast stream controller.
  ///
  /// Created lazily on the first [watchAll] subscription and kept alive as long
  /// as at least one subscriber exists. When the last subscriber cancels, the
  /// controller is closed and set to `null` so a fresh one is created on the
  /// next subscription.
  StreamController<List<HistoryItem>>? _broadcastController;

  /// The single Hive box watcher subscription.
  StreamSubscription<BoxEvent>? _boxSubscription;

  @override
  Stream<List<HistoryItem>> watchAll() {
    if (_broadcastController == null || _broadcastController!.isClosed) {
      _broadcastController = StreamController<List<HistoryItem>>.broadcast(
        onListen: _onFirstListener,
        onCancel: _onLastCancel,
      );
    }

    // Wrap the broadcast stream in a per-subscriber stream that seeds the
    // current state immediately. This ensures every new subscriber gets the
    // current snapshot without waiting for the next box change event.
    final controller = StreamController<List<HistoryItem>>();

    // Forward all broadcast events to this subscriber.
    late final StreamSubscription<List<HistoryItem>> broadcastSub;
    controller.onListen = () {
      broadcastSub = _broadcastController!.stream.listen(
        controller.add,
        onError: controller.addError,
      );

      // Seed with current state.
      _emitInitialSnapshot(controller);
    };

    controller.onCancel = () {
      broadcastSub.cancel();
      controller.close();
    };

    return controller.stream;
  }

  /// Called by the broadcast controller when its first listener subscribes.
  /// Sets up the Hive box watcher.
  void _onFirstListener() {
    _boxSubscription?.cancel();
    _boxSubscription = _box.watch().listen((_) {
      _emitCurrentState();
    });
  }

  /// Called by the broadcast controller when its last listener cancels.
  /// Tears down the Hive box watcher and the broadcast controller.
  void _onLastCancel() {
    _boxSubscription?.cancel();
    _boxSubscription = null;
    // Close and null out the broadcast controller so a fresh one is created
    // on the next watchAll() call.
    _broadcastController?.close();
    _broadcastController = null;
  }

  /// Emits the current state of the box into the given [controller].
  Future<void> _emitInitialSnapshot(
    StreamController<List<HistoryItem>> controller,
  ) async {
    if (!controller.isClosed) {
      final items = await getAll();
      if (!controller.isClosed) {
        controller.add(items);
      }
    }
  }

  /// Reads the current box state and pushes it to the broadcast controller.
  Future<void> _emitCurrentState() async {
    if (_broadcastController != null &&
        !_broadcastController!.isClosed &&
        _broadcastController!.hasListener) {
      final allItems = await getAll();
      if (_broadcastController != null &&
          !_broadcastController!.isClosed &&
          _broadcastController!.hasListener) {
        _broadcastController!.add(allItems);
      }
    }
  }
}
