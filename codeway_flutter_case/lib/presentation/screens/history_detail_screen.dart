import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../domain/enums/processing_type.dart';
import '../controllers/result_controller.dart';
import '../widgets/before_after_view.dart';

class HistoryDetailScreen extends GetView<ResultController> {
  const HistoryDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History Detail')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Obx(() {
          final record = controller.record.value;
          if (record == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final resultWidget = switch (record.type) {
            ProcessingType.face => BeforeAfterView(
                beforePath: record.originalPath,
                afterPath: record.resultPath,
              ),
            ProcessingType.document => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'PDF path',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SelectableText(record.pdfPath ?? 'Missing PDF path'),
                ],
              ),
          };

          return ListView(
            children: [
              resultWidget,
              const SizedBox(height: 24),
              Text(
                'Metadata',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text('Type: ${record.type.name}'),
              Text('Created: ${record.createdAt.toLocal()}'),
              const SizedBox(height: 8),
              SelectableText('Original: ${record.originalPath}'),
              SelectableText('Result: ${record.resultPath}'),
            ],
          );
        }),
      ),
    );
  }
}

