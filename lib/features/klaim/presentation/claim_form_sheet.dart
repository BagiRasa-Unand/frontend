import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../donasi/data/food_listing.dart';
import '../../donasi/presentation/widgets/food_photo.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../data/claim.dart';
import '../data/claim_repository.dart';
import '../logic/claim_form_controller.dart';
import 'claim_detail_screen.dart';

/// Menampilkan bottom sheet "Form Klaim" untuk sebuah [FoodListing].
Future<void> showClaimSheet(BuildContext context, FoodListing listing) {
  final claimRepo = context.read<ClaimRepository>();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.overlay,
    builder: (sheetContext) => ChangeNotifierProvider(
      create: (_) =>
          ClaimFormController(listing: listing, claimRepository: claimRepo),
      child: ClaimFormSheet(listing: listing),
    ),
  );
}

/// Form Klaim — one question (how many portions), one status line, one action.
class ClaimFormSheet extends StatelessWidget {
  const ClaimFormSheet({super.key, required this.listing});

  final FoodListing listing;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ClaimFormController>();
    final pickupPoint = context.read<PickupPointRepository>().getById(
      listing.pickupPointId,
    );
    final blocked = controller.variant == ClaimFormVariant.blocked;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.r28),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _DragHandle(),
                  if (kShowDemoControls) ...[
                    _VariantSwitcher(controller: controller),
                    const SizedBox(height: 12),
                  ],
                  _Header(onClose: () => Navigator.of(context).pop()),
                  const SizedBox(height: 16),
                  _ListingSummary(
                    listing: listing,
                    pickupPointName: pickupPoint?.name ?? 'Titik pengambilan',
                  ),
                  if (!blocked) ...[
                    const SizedBox(height: 28),
                    _QuantityStepper(controller: controller),
                  ],
                  const SizedBox(height: 24),
                  _StatusNote(controller: controller),
                  const SizedBox(height: 20),
                  _Actions(controller: controller),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 5,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppColors.handle,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text('Klaim makanan', style: AppTextStyles.heroTitle)),
        Tooltip(
          message: 'Tutup',
          child: Material(
            color: AppColors.neutralButton,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onClose,
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 34,
                height: 34,
                child: Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ListingSummary extends StatelessWidget {
  const _ListingSummary({required this.listing, required this.pickupPointName});

  final FoodListing listing;
  final String pickupPointName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.r12),
            child: SizedBox(
              width: 60,
              height: 60,
              child: listing.photoPath != null && listing.photoPath!.isNotEmpty
                  ? buildFoodPhoto(listing.photoPath!, fit: BoxFit.cover)
                  : const ColoredBox(
                      color: AppColors.border,
                      child: Icon(
                        Icons.restaurant_rounded,
                        size: 24,
                        color: AppColors.slate,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  pickupPointName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  'Sisa ${listing.quantityRemaining} ${listing.unit} · '
                  '${_timeLeftText(listing.timeLeftAt(DateTime.now()))}',
                  style: AppTextStyles.caption.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _timeLeftText(Duration d) {
    if (d == Duration.zero) return 'waktu habis';
    if (d.inHours > 0) return '${d.inHours}j ${d.inMinutes % 60}m lagi';
    return '${d.inMinutes}m lagi';
  }
}

/// Big centred stepper with chunky round buttons.
class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({required this.controller});

  final ClaimFormController controller;

  @override
  Widget build(BuildContext context) {
    final unit = controller.listing.unit;
    return Column(
      children: [
        Text(
          'Berapa $unit?',
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _StepperButton(
              icon: Icons.remove_rounded,
              tooltip: 'Kurangi',
              enabled: controller.canDecrement,
              onTap: controller.decrement,
            ),
            SizedBox(
              width: 104,
              child: Text(
                '${controller.quantity}',
                textAlign: TextAlign.center,
                style: AppTextStyles.largeTitle.copyWith(
                  fontSize: 48,
                  height: 1,
                ),
              ),
            ),
            _StepperButton(
              icon: Icons.add_rounded,
              tooltip: 'Tambah',
              enabled: controller.canIncrement,
              onTap: controller.increment,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Maks. ${controller.maxQuantity} $unit per klaim, supaya semua kebagian.',
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(fontSize: 13),
        ),
      ],
    );
  }
}

class _StepperButton extends StatefulWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_StepperButton> createState() => _StepperButtonState();
}

class _StepperButtonState extends State<_StepperButton> {
  static const double _edge = 3;
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.enabled) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
        onTap: enabled ? widget.onTap : null,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: 52,
          height: 52,
          margin: const EdgeInsets.only(bottom: _edge),
          transform: Matrix4.translationValues(0, _pressed ? _edge : 0, 0),
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border, width: 2),
            boxShadow: _pressed
                ? null
                : const [
                    BoxShadow(
                      color: AppColors.border,
                      blurRadius: 0,
                      offset: Offset(0, _edge),
                    ),
                  ],
          ),
          child: Icon(
            widget.icon,
            size: 26,
            color: enabled ? AppColors.textPrimary : AppColors.border,
          ),
        ),
      ),
    );
  }
}

/// One quiet line telling the user what happens next.
class _StatusNote extends StatelessWidget {
  const _StatusNote({required this.controller});

  final ClaimFormController controller;

  @override
  Widget build(BuildContext context) {
    final (icon, color, background, text) = switch (controller.variant) {
      ClaimFormVariant.normal => (
        Icons.hourglass_empty_rounded,
        AppColors.textSecondary,
        AppColors.background,
        'Donatur akan menyetujui klaimmu dulu. Kamu dapat notifikasi '
            'setelah diterima.',
      ),
      ClaimFormVariant.queue => (
        Icons.schedule_rounded,
        AppColors.amberDark,
        AppColors.amberSoft,
        'Kamu masuk antrean ke-${controller.queuePositionForNewClaim}. '
            'Kami kabari kalau ada porsi yang tersedia.',
      ),
      ClaimFormVariant.blocked => (
        Icons.lock_outline_rounded,
        AppColors.dangerDark,
        AppColors.dangerSoft,
        'Kamu sudah punya klaim aktif untuk makanan ini. Cek statusnya '
            'di tab Klaim.',
      ),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.caption.copyWith(
                fontSize: 13,
                height: 1.45,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.controller});

  final ClaimFormController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.variant == ClaimFormVariant.blocked) {
      return ChunkyButton(
        label: 'Mengerti',
        height: 54,
        borderRadius: AppRadius.r14,
        onTap: () => Navigator.of(context).pop(),
      );
    }

    final queued = controller.variant == ClaimFormVariant.queue;
    final submitting = controller.isSubmitting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChunkyButton(
          label: submitting
              ? 'Mengirim...'
              : queued
              ? 'Masuk antrean'
              : 'Ajukan klaim',
          height: 54,
          borderRadius: AppRadius.r14,
          onTap: submitting ? null : () => _submit(context),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: submitting ? null : () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            minimumSize: const Size.fromHeight(44),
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
    );
  }

  Future<void> _submit(BuildContext context) async {
    final navigator = Navigator.of(context);
    final claimRepo = context.read<ClaimRepository>();

    final result = await controller.submitClaim(
      claimantId: kCurrentUserId,
      claimantName: kCurrentUserName,
    );
    if (!context.mounted) return;

    if (!result.ok) {
      AppSnackBar.show(
        context,
        AppSnackBar.create(
          content: Text(result.error ?? 'Gagal mengajukan klaim'),
          tone: AppSnackBarTone.error,
        ),
      );
      return;
    }

    final claim = result.claim!;
    final isQueued = claim.status == ClaimStatus.antre;
    final queuePos = claimRepo.queuePosition(claim.id);
    AppSnackBar.show(
      context,
      AppSnackBar.create(
        content: Text(
          isQueued
              ? 'Kamu masuk antrean ke-${queuePos ?? 1}'
              : 'Klaim diajukan',
        ),
      ),
    );
    navigator.pop();
    navigator.push(
      MaterialPageRoute(builder: (_) => ClaimDetailScreen(claimId: claim.id)),
    );
  }
}

/// Demo-only switcher to preview the three variants (kShowDemoControls).
class _VariantSwitcher extends StatelessWidget {
  const _VariantSwitcher({required this.controller});

  final ClaimFormController controller;

  static const Map<ClaimFormVariant, String> _labels = {
    ClaimFormVariant.normal: 'Normal',
    ClaimFormVariant.queue: 'Antrean',
    ClaimFormVariant.blocked: 'Terkunci',
  };

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final entry in _labels.entries)
          ChoiceChip(
            label: Text('Demo: ${entry.value}', style: AppTextStyles.chip),
            selected: controller.variant == entry.key,
            onSelected: (_) => controller.setPreviewVariant(entry.key),
          ),
      ],
    );
  }
}
