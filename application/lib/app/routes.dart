import 'package:get/get.dart';

import 'placeholder_screen.dart';

abstract class AppRoutes {
  static const home = '/';
  static const capture = '/capture';
  static const processing = '/processing';
  static const result = '/result';
  static const historyDetail = '/history-detail';

  static final pages = <GetPage>[
    GetPage(
      name: home,
      page: () => const PlaceholderScreen(title: 'Home'),
    ),
  ];
}
