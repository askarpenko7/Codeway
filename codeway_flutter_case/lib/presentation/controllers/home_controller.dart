import 'package:get/get.dart';

import '../../data/models/processing_record.dart';
import '../../data/repositories/history_repository.dart';

class HomeController extends GetxController {
  HomeController({required this.historyRepository});

  final HistoryRepository historyRepository;

  final entries = <MapEntry<dynamic, ProcessingRecord>>[].obs;

  @override
  void onReady() {
    super.onReady();
    load();
  }

  void load() {
    entries.value = historyRepository.getAllEntries();
  }

  Future<void> deleteEntry(dynamic key) async {
    await historyRepository.delete(key);
    load();
  }
}

