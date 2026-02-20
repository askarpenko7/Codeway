import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:application/core/utils/file_paths.dart';
import 'package:application/features/history/data/models/history_item_model.dart';

import 'app/app.dart';

/// Hive box name for history items.
///
/// Defined at the top level so it can be referenced consistently across
/// the application (e.g., in tests or migrations).
const String kHistoryBoxName = 'history';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── File paths initialisation ────────────────────────────────────────────
  // Must be called before Hive or any service that reads stored file paths,
  // because it caches the current app documents directory which may change
  // between iOS launches (sandbox UUID rotation).
  await FilePaths.init();

  // ── Hive initialisation ──────────────────────────────────────────────────
  await Hive.initFlutter();

  // Register type adapters *after* Hive.initFlutter() but *before* opening
  // any box that uses them.
  Hive
    ..registerAdapter(ProcessingTypeAdapter())
    ..registerAdapter(HistoryItemModelAdapter());

  // Open the history box and register it in GetX DI so that
  // InitialBinding can resolve it when constructing HistoryRepositoryImpl.
  final historyBox = await Hive.openBox<HistoryItemModel>(kHistoryBoxName);
  Get.put<Box<HistoryItemModel>>(historyBox);

  runApp(const ImageFlowApp());
}
