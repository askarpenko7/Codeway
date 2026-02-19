import 'dart:io';

import 'package:flutter/material.dart';

class BeforeAfterView extends StatelessWidget {
  const BeforeAfterView({
    super.key,
    required this.beforePath,
    required this.afterPath,
  });

  final String beforePath;
  final String afterPath;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _LabeledImage(
            label: 'Before',
            path: beforePath,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _LabeledImage(
            label: 'After',
            path: afterPath,
          ),
        ),
      ],
    );
  }
}

class _LabeledImage extends StatelessWidget {
  const _LabeledImage({required this.label, required this.path});

  final String label;
  final String path;

  @override
  Widget build(BuildContext context) {
    final file = File(path);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(file, fit: BoxFit.cover),
            ),
          ),
        ),
      ],
    );
  }
}

