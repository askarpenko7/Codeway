import 'package:get/get.dart';

import '../../presentation/screens/capture_screen.dart';
import '../../presentation/screens/history_detail_screen.dart';
import '../../presentation/screens/home_screen.dart';
import '../../presentation/screens/processing_screen.dart';
import '../../presentation/screens/result_screen.dart';
import '../bindings/capture_binding.dart';
import '../bindings/home_binding.dart';
import '../bindings/processing_binding.dart';
import '../bindings/result_binding.dart';
import 'app_routes.dart';

abstract final class AppPages {
  static const initial = AppRoutes.home;

  static final pages = <GetPage<dynamic>>[
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeScreen(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: AppRoutes.capture,
      page: () => const CaptureScreen(),
      binding: CaptureBinding(),
    ),
    GetPage(
      name: AppRoutes.processing,
      page: () => const ProcessingScreen(),
      binding: ProcessingBinding(),
    ),
    GetPage(
      name: AppRoutes.result,
      page: () => const ResultScreen(),
      binding: ResultBinding(),
    ),
    GetPage(
      name: AppRoutes.historyDetail,
      page: () => const HistoryDetailScreen(),
      binding: ResultBinding(),
    ),
  ];
}

