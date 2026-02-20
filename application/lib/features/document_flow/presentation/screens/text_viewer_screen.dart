import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';
import 'package:application/features/document_flow/presentation/controllers/text_viewer_controller.dart';

/// Full-screen viewer for OCR-extracted text.
///
/// Displays the recognized text in a scrollable body with comfortable padding
/// and readable typography. The bottom action bar provides Copy, Share, and
/// Save actions.
///
/// Receives the text string via [Get.arguments] as a [String].
class TextViewerScreen extends GetView<TextViewerController> {
  const TextViewerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const AppTopBar(title: 'Extracted Text', showBack: true),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: [
                    // Scrollable text body
                    Expanded(
                      child: controller.text.isEmpty
                          ? const Center(
                              child: Text(
                                'No text available',
                                style: AppTypography.caption,
                              ),
                            )
                          : Scrollbar(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                ),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    controller.text,
                                    style: AppTypography.body.copyWith(
                                      height: 1.6,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),

                    // Action bar
                    AppActionBar(
                      items: [
                        ActionBarItem(
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: AppColors.textPrimary,
                            size: 20,
                          ),
                          label: 'Copy',
                          onTap: controller.copyText,
                        ),
                        ActionBarItem(
                          icon: const Icon(
                            Icons.share_outlined,
                            color: AppColors.textPrimary,
                            size: 20,
                          ),
                          label: 'Share',
                          onTap: controller.shareText,
                        ),
                        ActionBarItem(
                          icon: const Icon(
                            Icons.download_outlined,
                            color: AppColors.textPrimary,
                            size: 20,
                          ),
                          label: 'Save',
                          onTap: controller.saveText,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
