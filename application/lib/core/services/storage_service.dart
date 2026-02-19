import 'package:hive/hive.dart';

abstract class StorageService {
  static const String historyBoxName = 'processing_history';

  static Future<Box<Map>> openHistoryBox() async {
    if (Hive.isBoxOpen(historyBoxName)) {
      return Hive.box<Map>(historyBoxName);
    }
    return Hive.openBox<Map>(historyBoxName);
  }
}
