import 'package:flutter/material.dart';

import '../../data/models/processing_record.dart';
import '../../domain/enums/processing_type.dart';

class HistoryTile extends StatelessWidget {
  const HistoryTile({
    super.key,
    required this.record,
    required this.onTap,
    required this.onDelete,
  });

  final ProcessingRecord record;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final badgeText = record.type == ProcessingType.face ? 'Face' : 'Document';
    final badgeColor = record.type == ProcessingType.face
        ? Colors.deepPurple
        : Colors.teal;

    return ListTile(
      title: Text(badgeText),
      subtitle: Text(record.createdAt.toLocal().toString()),
      trailing: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: badgeColor.withAlpha(31),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: badgeColor.withAlpha(77)),
            ),
            child: Text(
              badgeText,
              style: TextStyle(color: badgeColor),
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

