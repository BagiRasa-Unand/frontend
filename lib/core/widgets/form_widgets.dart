import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';

/// Shared building blocks for the grouped (iOS Settings-style) forms.

/// Centered title with a round back button on the left.
class FormTopBar extends StatelessWidget {
  const FormTopBar({super.key, required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Tooltip(
              message: 'Kembali',
              child: Material(
                color: AppColors.surface,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onBack,
                  customBorder: const CircleBorder(),
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      size: 22,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Text(title, style: AppTextStyles.heading.copyWith(fontSize: 17)),
        ],
      ),
    );
  }
}

/// Section title above a card, with an optional trailing hint and error line.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.error,
  });

  final String title;
  final String? trailing;
  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (trailing != null)
                  Text(
                    trailing!,
                    style: AppTextStyles.caption.copyWith(fontSize: 13),
                  ),
              ],
            ),
          ),
          child,
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 6),
              child: Text(
                error!,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 13,
                  color: AppColors.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// White rounded group whose children are separated by hairlines.
class FormGroup extends StatelessWidget {
  const FormGroup({super.key, required this.children, this.dividerIndent = 16});

  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Padding(
                padding: EdgeInsets.only(left: dividerIndent),
                child: const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Borderless text field with an optional small label above it.
class FormTextRow extends StatelessWidget {
  const FormTextRow({
    super.key,
    required this.hint,
    required this.controller,
    this.onChanged,
    this.label,
    this.error,
    this.maxLines = 1,
  });

  final String? label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String? error;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null)
            Text(
              label!,
              style: AppTextStyles.caption.copyWith(
                fontSize: 13,
                color: error != null
                    ? AppColors.error
                    : AppColors.textSecondary,
              ),
            ),
          TextField(
            controller: controller,
            onChanged: onChanged,
            minLines: 1,
            maxLines: maxLines,
            style: AppTextStyles.body.copyWith(fontSize: 16, height: 1.4),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTextStyles.body.copyWith(
                fontSize: 16,
                height: 1.4,
                color: AppColors.slate,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.only(top: 4),
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                error!,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 13,
                  color: AppColors.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tappable row with a label and a value pill on the right (time, date...).
class FormValueRow extends StatelessWidget {
  const FormValueRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.hasError = false,
    this.placeholder = false,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool hasError;

  /// True when [value] is a prompt ("Pilih waktu") rather than a real value.
  final bool placeholder;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.body.copyWith(fontSize: 16),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: hasError
                    ? AppColors.dangerSoft
                    : AppColors.neutralButton,
                borderRadius: BorderRadius.circular(AppRadius.r8),
              ),
              child: Text(
                value,
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 16,
                  fontWeight: placeholder ? FontWeight.w600 : FontWeight.w700,
                  color: hasError
                      ? AppColors.dangerDark
                      : placeholder
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty: a tappable "add photo" tile. With [preview]: the photo with
/// Ganti / Hapus pills.
class FormPhotoTile extends StatelessWidget {
  const FormPhotoTile({
    super.key,
    required this.emptyLabel,
    required this.onPick,
    required this.onRemove,
    this.preview,
  });

  final String emptyLabel;
  final Widget? preview;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final preview = this.preview;
    if (preview == null) {
      return Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r16),
        child: InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(AppRadius.r16),
          child: SizedBox(
            height: 96,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.add_a_photo_outlined,
                  size: 26,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 6),
                Text(
                  emptyLabel,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 15,
                    color: AppColors.primaryDeep,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.r16),
      child: SizedBox(
        height: 190,
        child: Stack(
          fit: StackFit.expand,
          children: [
            preview,
            Positioned(
              right: 10,
              bottom: 10,
              child: Row(
                children: [
                  _PhotoAction(label: 'Ganti', onTap: onPick),
                  const SizedBox(width: 8),
                  _PhotoAction(
                    label: 'Hapus',
                    onTap: onRemove,
                    destructive: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoAction extends StatelessWidget {
  const _PhotoAction({
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: AppTextStyles.badge.copyWith(
              fontSize: 13,
              color: destructive ? AppColors.dangerDark : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
