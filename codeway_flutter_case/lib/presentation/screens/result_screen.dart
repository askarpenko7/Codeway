import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../domain/enums/processing_type.dart';
import '../controllers/result_controller.dart';
import '../widgets/before_after_view.dart';

class ResultScreen extends GetView<ResultController> {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Obx(() {
          final record = controller.record.value;
          if (record == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final content = switch (record.type) {
            ProcessingType.face => BeforeAfterView(
                beforePath: record.originalPath,
                afterPath: record.resultPath,
              ),
            ProcessingType.document => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'PDF generated',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(record.pdfPath ?? 'Missing PDF path'),
                ],
              ),
          };

          return Column(
            children: [
              Expanded(child: content),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: controller.done,
                child: const Text('Done'),
              ),
            ],
          );
        }),
      ),
    );
  }
}

