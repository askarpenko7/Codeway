import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:application/core/bindings/initial_binding.dart';

import 'routes.dart';
import 'theme.dart';

/// Global [RouteObserver] that allows individual screens to react to route
/// visibility changes (e.g. a pushed screen being popped, revealing this one).
///
/// Registered as a navigator observer in [GetMaterialApp] and accessed by
/// screens that need route-awareness (e.g. [CameraScreen] to pause/resume
/// the camera hardware).
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

class ImageFlowApp extends StatelessWidget {
  const ImageFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'ImageFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      defaultTransition: Transition.native,
      initialBinding: InitialBinding(),
      initialRoute: AppRoutes.home,
      getPages: AppRoutes.pages,
      navigatorObservers: [routeObserver],
    );
  }
}
