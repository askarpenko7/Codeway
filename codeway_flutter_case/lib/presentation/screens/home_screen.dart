import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../controllers/home_controller.dart';
import '../models/navigation_args.dart';
import '../widgets/history_tile.dart';

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.capture),
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Capture'),
      ),
      body: Obx(() {
        final entries = controller.entries;
        if (entries.isEmpty) {
          return const Center(
            child: Text('No history yet. Capture an image to start.'),
          );
        }

        return ListView.separated(
          itemCount: entries.length,
          separatorBuilder: (_, index) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final entry = entries[index];
            return HistoryTile(
              record: entry.value,
              onTap: () => Get.toNamed(
                AppRoutes.historyDetail,
                arguments: HistoryDetailArgs(
                  hiveKey: entry.key,
                  record: entry.value,
                ),
              ),
              onDelete: () => controller.deleteEntry(entry.key),
            );
          },
        );
      }),
    );
  }
}

