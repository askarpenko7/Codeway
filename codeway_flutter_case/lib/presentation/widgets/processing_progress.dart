import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/processing_controller.dart';

class ProcessingProgress extends GetView<ProcessingController> {
  const ProcessingProgress({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(value: controller.progress.value),
          const SizedBox(height: 12),
          Text(
            controller.processStep.value,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

