import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';

/// iOS-style action sheet: camera or gallery. Returns the chosen source,
/// or null when dismissed. [title] lets callers say what the photo is for.
Future<ImageSource?> showPhotoSourceSheet(
  BuildContext context, {
  String title = 'Tambah foto',
}) {
  return showModalBottomSheet<ImageSource>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.overlay,
    builder: (_) => _PhotoSourceSheet(title: title),
  );
}

class _PhotoSourceSheet extends StatelessWidget {
  const _PhotoSourceSheet({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.r28),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.handle,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(title, style: AppTextStyles.heroTitle),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.r20),
                ),
                child: const Column(
                  children: [
                    _Option(
                      source: ImageSource.camera,
                      icon: Icons.photo_camera_rounded,
                      title: 'Ambil foto',
                      subtitle: 'Buka kamera',
                      top: true,
                    ),
                    Padding(
                      padding: EdgeInsets.only(left: 68),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.border,
                      ),
                    ),
                    _Option(
                      source: ImageSource.gallery,
                      icon: Icons.photo_library_rounded,
                      title: 'Pilih dari galeri',
                      subtitle: 'Foto yang sudah ada di ponsel',
                      top: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(
                  'Batal',
                  style: AppTextStyles.button.copyWith(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.source,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.top,
  });

  final ImageSource source;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool top;

  @override
  Widget build(BuildContext context) {
    final radius = top
        ? const BorderRadius.vertical(top: Radius.circular(AppRadius.r20))
        : const BorderRadius.vertical(bottom: Radius.circular(AppRadius.r20));
    return InkWell(
      borderRadius: radius,
      onTap: () => Navigator.of(context).pop(source),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.r12),
              ),
              child: Icon(icon, size: 22, color: AppColors.primaryDeep),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.slate),
          ],
        ),
      ),
    );
  }
}
