import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:application/core/bindings/initial_binding.dart';

import 'routes.dart';
import 'theme.dart';

class ImageFlowApp extends StatelessWidget {
  const ImageFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'ImageFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      initialBinding: InitialBinding(),
      initialRoute: AppRoutes.home,
      getPages: AppRoutes.pages,
    );
  }
}
