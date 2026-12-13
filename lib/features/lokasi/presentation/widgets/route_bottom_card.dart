import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/chunky_button.dart';
import '../../data/route_service.dart';
import '../../logic/countdown_controller.dart';
import '../../logic/route_controller.dart';

/// Bottom sheet for the route screen: destination, ETA, mode, one action.
class RouteBottomCard extends StatelessWidget {
  const RouteBottomCard({
    super.key,
    required this.controller,
    required this.pickupPointName,
    required this.onRequestLocation,
    this.address,
    this.listingName,
  });

  final RouteController controller;
  final String pickupPointName;
  final String? address;
  final String? listingName;
  final VoidCallback onRequestLocation;

  @override
  Widget build(BuildContext context) {
    final countdown = controller.countdownController;
    final isEstimate = controller.routeResult?.isEstimate ?? true;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.r28),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.sheetShadow,
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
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
              const SizedBox(height: 16),
              _Destination(
                name: pickupPointName,
                subtitle: listingName ?? address,
                countdown: countdown,
              ),
              const SizedBox(height: 18),
              ..._body(),
              const SizedBox(height: 10),
              Text(
                isEstimate
                    ? '© OpenStreetMap contributors'
                    : '© OpenStreetMap contributors · Rute oleh OSRM',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body() {
    switch (controller.state) {
      case RouteViewState.needsLocation:
        return [
          _Notice(
            icon: Icons.location_off_rounded,
            text: 'Lokasimu belum tersedia, jadi rute belum bisa dihitung.',
          ),
          const SizedBox(height: 14),
          ChunkyButton(
            label: 'Izinkan lokasi',
            height: 54,
            borderRadius: AppRadius.r14,
            onTap: onRequestLocation,
          ),
        ];
      case RouteViewState.loading:
        return [
          SizedBox(
            height: 132,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Menghitung rute...',
                  style: AppTextStyles.caption.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ];
      case RouteViewState.ready:
        final following = controller.isFollowing;
        return [
          _Eta(controller: controller),
          const SizedBox(height: 16),
          _ModeSwitch(mode: controller.mode, onChanged: controller.toggleMode),
          const SizedBox(height: 16),
          following
              ? ChunkyButton(
                  label: 'Berhenti',
                  height: 54,
                  borderRadius: AppRadius.r14,
                  fillColor: AppColors.dangerSoft,
                  shadowColor: AppColors.dangerSoftShadow,
                  textColor: AppColors.dangerDark,
                  icon: const Icon(
                    Icons.stop_rounded,
                    size: 20,
                    color: AppColors.dangerDark,
                  ),
                  onTap: controller.stopFollowing,
                )
              : ChunkyButton(
                  label: 'Mulai',
                  height: 54,
                  borderRadius: AppRadius.r14,
                  icon: const Icon(
                    Icons.navigation_rounded,
                    size: 20,
                    color: AppColors.surface,
                  ),
                  onTap: controller.startFollowing,
                ),
        ];
    }
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.name,
    required this.subtitle,
    required this.countdown,
  });

  final String name;
  final String? subtitle;
  final CountdownController? countdown;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.sectionTitle,
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 13),
                ),
              ],
            ],
          ),
        ),
        if (countdown != null) ...[
          const SizedBox(width: 12),
          _CountdownPill(controller: countdown!),
        ],
      ],
    );
  }
}

/// Compact live countdown, coloured by urgency.
class _CountdownPill extends StatelessWidget {
  const _CountdownPill({required this.controller});

  final CountdownController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final (background, foreground) = switch (controller.level) {
          CountdownLevel.normal => (
            AppColors.primarySoft,
            AppColors.primaryDeep,
          ),
          CountdownLevel.warning => (AppColors.amberSoft, AppColors.amberDark),
          CountdownLevel.critical => (
            AppColors.dangerSoft,
            AppColors.dangerDark,
          ),
          CountdownLevel.expired => (
            AppColors.neutralButton,
            AppColors.textSecondary,
          ),
        };
        final d = controller.remaining;
        final m = (d.inMinutes % 60).toString().padLeft(2, '0');
        final s = (d.inSeconds % 60).toString().padLeft(2, '0');
        final text = d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.timer_outlined, size: 15, color: foreground),
              const SizedBox(width: 4),
              Text(
                text,
                style: AppTextStyles.badge.copyWith(
                  fontSize: 13,
                  color: foreground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Big "6 mnt · 450 m" line, Apple Maps style.
class _Eta extends StatelessWidget {
  const _Eta({required this.controller});

  final RouteController controller;

  @override
  Widget build(BuildContext context) {
    final isEstimate = controller.routeResult?.isEstimate ?? true;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          _duration(controller.estimatedDuration),
          style: AppTextStyles.largeTitle.copyWith(fontSize: 32, height: 1),
        ),
        const SizedBox(width: 10),
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text(
            _distance(controller.remainingDistanceMeters),
            style: AppTextStyles.body.copyWith(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const Spacer(),
        if (controller.hasArrived)
          _Tag(
            text: 'Sudah sampai',
            color: AppColors.primaryDeep,
            background: AppColors.primarySoft,
          )
        else if (isEstimate)
          const _Tag(
            text: 'Perkiraan garis lurus',
            color: AppColors.textSecondary,
            background: AppColors.neutralButton,
          ),
      ],
    );
  }

  String _distance(double? meters) {
    if (meters == null) return '--';
    if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(1)} km';
    return '${meters.round()} m';
  }

  String _duration(Duration? d) {
    if (d == null) return '--';
    final minutes = d.inMinutes;
    if (minutes < 1) return '< 1 mnt';
    if (minutes >= 60) return '${minutes ~/ 60}j ${minutes % 60}m';
    return '$minutes mnt';
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.text,
    required this.color,
    required this.background,
  });

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(text, style: AppTextStyles.badge.copyWith(color: color)),
    );
  }
}

/// Segmented control: neutral track, selected segment white with a 3D edge.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final TravelMode mode;
  final ValueChanged<TravelMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.neutralButton,
        borderRadius: BorderRadius.circular(AppRadius.r14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _segment(
            TravelMode.walking,
            'Jalan kaki',
            Icons.directions_walk_rounded,
          ),
          const SizedBox(width: 4),
          _segment(TravelMode.motor, 'Motor', Icons.two_wheeler_rounded),
        ],
      ),
    );
  }

  Widget _segment(TravelMode value, String label, IconData icon) {
    final selected = mode == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.only(bottom: 2),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: AppColors.border,
                      blurRadius: 0,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.chip.copyWith(
                  fontSize: 14,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.caption.copyWith(fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
