import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../data/location_service.dart';
import '../logic/location_gate_controller.dart';
import 'manual_location_picker_screen.dart';

/// Result object returned by location resolution workflows.
class LocationGateResult {
  const LocationGateResult({
    this.position,
    this.isManual = false,
    this.cancelled = false,
  });

  final LatLng? position;
  final bool isManual;
  final bool cancelled;

  factory LocationGateResult.success(LatLng position, {bool isManual = false}) {
    return LocationGateResult(position: position, isManual: isManual);
  }

  factory LocationGateResult.cancelled() {
    return const LocationGateResult(cancelled: true);
  }
}

/// Checks location readiness before a location-dependent action.
///
/// Returns immediately when permission is granted and a position is read;
/// otherwise opens [LocationGateScreen].
Future<LocationGateResult> ensureLocation(
  BuildContext context, {
  bool allowManual = false,
}) async {
  final service = context.read<LocationService>();
  final status = await service.checkStatus();

  if (status == LocationStatus.granted) {
    final position = await service.getCurrentLatLng();
    if (position != null) return LocationGateResult.success(position);
  }

  if (!context.mounted) return LocationGateResult.cancelled();

  final result = await Navigator.of(context).push<LocationGateResult>(
    MaterialPageRoute(
      builder: (_) => LocationGateScreen(allowManual: allowManual),
    ),
  );
  return result ?? LocationGateResult.cancelled();
}

/// Izin Lokasi — mascot, one title, one sentence, one main action.
/// The state (permission / blocked / GPS off) always comes from the device.
class LocationGateScreen extends StatefulWidget {
  const LocationGateScreen({super.key, this.allowManual = false});

  final bool allowManual;

  @override
  State<LocationGateScreen> createState() => _LocationGateScreenState();
}

class _LocationGateScreenState extends State<LocationGateScreen> {
  late final LocationGateController _controller;

  @override
  void initState() {
    super.initState();
    _controller = LocationGateController(
      service: context.read<LocationService>(),
      onResolved: (position) {
        if (mounted)
          Navigator.of(context).pop(LocationGateResult.success(position));
      },
      onShowHint: (message) {
        if (!mounted) return;
        AppSnackBar.hideCurrent();
        AppSnackBar.show(
          context,
          AppSnackBar.create(
            content: Text(message),
            tone: AppSnackBarTone.info,
          ),
        );
      },
    );
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _controller.checkStatus(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _cancel() => Navigator.of(context).pop(LocationGateResult.cancelled());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Tooltip(
                  message: 'Tutup',
                  child: Material(
                    color: AppColors.surface,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: _cancel,
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.close_rounded,
                          size: 22,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: LocationGateView(
                  controller: _controller,
                  allowManual: widget.allowManual,
                  onResult: (result) => Navigator.of(context).pop(result),
                  onCancel: _cancel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable body: content centred, actions pinned to the bottom.
class LocationGateView extends StatelessWidget {
  const LocationGateView({
    super.key,
    required this.controller,
    this.allowManual = false,
    this.onResult,
    this.onCancel,
  });

  final LocationGateController controller;
  final bool allowManual;
  final ValueChanged<LocationGateResult>? onResult;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final copy = _GateCopy.of(controller.gateState);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    const _Mascot(),
                    const SizedBox(height: 24),
                    Text(
                      copy.title,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.largeTitle.copyWith(
                        fontSize: 26,
                        height: 32 / 26,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      copy.body,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        fontSize: 15,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (controller.gateState ==
                        LocationGateState.permissionNeeded) ...[
                      const SizedBox(height: 24),
                      const _Benefits(),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ChunkyButton(
              label: controller.isLoading ? 'Memeriksa...' : copy.action,
              height: 54,
              borderRadius: AppRadius.r14,
              onTap: controller.isLoading
                  ? null
                  : controller.handlePrimaryAction,
            ),
            if (allowManual) ...[
              const SizedBox(height: 10),
              ChunkyButton(
                label: 'Pilih lokasi manual',
                variant: ChunkyButtonVariant.neutral,
                fillColor: AppColors.surface,
                shadowColor: AppColors.border,
                height: 50,
                edge: 3,
                borderRadius: AppRadius.r14,
                icon: const Icon(
                  Icons.map_outlined,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
                onTap: () => _pickManually(context),
              ),
            ],
            const SizedBox(height: 2),
            TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                minimumSize: const Size.fromHeight(44),
              ),
              child: Text(
                'Nanti saja',
                style: AppTextStyles.button.copyWith(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickManually(BuildContext context) async {
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(builder: (_) => const ManualLocationPickerScreen()),
    );
    if (picked != null) {
      onResult?.call(LocationGateResult.success(picked, isManual: true));
    }
  }
}

class _GateCopy {
  const _GateCopy(this.title, this.body, this.action);

  final String title;
  final String body;
  final String action;

  static _GateCopy of(LocationGateState state) => switch (state) {
    LocationGateState.permissionNeeded => const _GateCopy(
      'Izinkan akses lokasi',
      'BagiRasa memakai lokasimu untuk menunjukkan makanan terdekat '
          'dan menghitung rute ke titik pengambilan.',
      'Izinkan lokasi',
    ),
    LocationGateState.permissionDeniedForever => const _GateCopy(
      'Izin lokasi diblokir',
      'Kamu pernah menolak izin lokasi. Aktifkan lagi lewat '
          'Pengaturan aplikasi.',
      'Buka pengaturan',
    ),
    LocationGateState.gpsOff => const _GateCopy(
      'GPS sedang mati',
      'Nyalakan GPS di perangkatmu supaya lokasi dan rute bisa dihitung.',
      'Aktifkan GPS',
    ),
  };
}

class _Mascot extends StatelessWidget {
  const _Mascot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      height: 180,
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
      ),
      padding: const EdgeInsets.all(24),
      child: Image.asset('assets/images/rasi_worried.png', fit: BoxFit.contain),
    );
  }
}

class _Benefits extends StatelessWidget {
  const _Benefits();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: const Column(
        children: [
          _BenefitRow(
            icon: Icons.storefront_rounded,
            text: 'Temukan makanan terdekat',
          ),
          _BenefitDivider(),
          _BenefitRow(
            icon: Icons.directions_walk_rounded,
            text: 'Hitung rute dan waktu tempuh',
          ),
          _BenefitDivider(),
          _BenefitRow(
            icon: Icons.timer_outlined,
            text: 'Sampai sebelum batas waktu',
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitDivider extends StatelessWidget {
  const _BenefitDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 32),
      child: Divider(height: 1, thickness: 1, color: AppColors.border),
    );
  }
}
