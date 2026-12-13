import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../logic/countdown_controller.dart';
import 'route_screen.dart';

/// Shows demo chips to jump between the four countdown levels.
/// Keep `false` for the final build.
const bool kShowCountdownDemoControls = false;

/// Hitung Mundur Pengambilan — a ring timer, one status line, the claim code,
/// and one action. Only data passed in by the caller is shown.
class CountdownScreen extends StatelessWidget {
  const CountdownScreen({
    super.key,
    required this.pickupDeadline,
    required this.listingName,
    required this.pickupPointName,
    this.pickupPointId,
    this.merchantName,
    this.orderCode,
    this.totalWindow = const Duration(minutes: 30),
  });

  final DateTime pickupDeadline;
  final String listingName;
  final String pickupPointName;

  /// When null, the "Lihat rute" action is hidden.
  final String? pickupPointId;
  final String? merchantName;

  /// Claim code shown to staff. When null, the code card is hidden.
  final String? orderCode;
  final Duration totalWindow;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CountdownController>(
      create: (_) => CountdownController(
        pickupDeadline: pickupDeadline,
        totalWindow: totalWindow,
      ),
      child: _CountdownBody(screen: this),
    );
  }
}

class _CountdownBody extends StatelessWidget {
  const _CountdownBody({required this.screen});

  final CountdownScreen screen;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CountdownController>();
    final level = controller.level;
    final expired = level == CountdownLevel.expired;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _TopBar(onBack: () => Navigator.of(context).pop()),
            if (kShowCountdownDemoControls) _DemoLevels(controller: controller),
            const SizedBox(height: 24),
            Center(child: _RingTimer(controller: controller)),
            const SizedBox(height: 24),
            _StatusLine(level: level, message: controller.statusMessage),
            const SizedBox(height: 28),
            if (screen.orderCode != null) ...[
              _CodeCard(code: screen.orderCode!, muted: expired),
              const SizedBox(height: 12),
            ],
            _PickupCard(
              listingName: screen.listingName,
              pickupPointName: screen.pickupPointName,
              merchantName: screen.merchantName,
            ),
          ],
        ),
      ),
      bottomNavigationBar: _ActionBar(
        expired: expired,
        onRoute: screen.pickupPointId == null
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RouteScreen(
                    pickupPointId: screen.pickupPointId!,
                    pickupDeadline: screen.pickupDeadline,
                    listingName: screen.listingName,
                  ),
                ),
              ),
        onBack: () => Navigator.of(context).pop(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Top bar
// ─────────────────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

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
          Text(
            'Waktu pengambilan',
            style: AppTextStyles.heading.copyWith(fontSize: 17),
          ),
        ],
      ),
    );
  }
}

/// Demo-only: jump to each level (kShowCountdownDemoControls).
class _DemoLevels extends StatelessWidget {
  const _DemoLevels({required this.controller});

  final CountdownController controller;

  static const Map<String, Duration> _presets = {
    'Normal': Duration(minutes: 24, seconds: 35),
    'Segera': Duration(minutes: 8),
    'Gawat': Duration(minutes: 2, seconds: 10),
    'Habis': Duration.zero,
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 6,
        children: [
          for (final entry in _presets.entries)
            ActionChip(
              label: Text('Demo: ${entry.key}', style: AppTextStyles.chip),
              onPressed: () => controller.setRemaining(entry.value),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Ring timer
// ─────────────────────────────────────────────────────────────────────────────

Color _levelColor(CountdownLevel level) => switch (level) {
  CountdownLevel.normal => AppColors.primary,
  CountdownLevel.warning => AppColors.amber,
  CountdownLevel.critical => AppColors.danger,
  CountdownLevel.expired => AppColors.slate,
};

class _RingTimer extends StatelessWidget {
  const _RingTimer({required this.controller});

  final CountdownController controller;

  static const double _size = 240;

  @override
  Widget build(BuildContext context) {
    final level = controller.level;
    final deadline = controller.deadline;
    final clock =
        '${deadline.hour.toString().padLeft(2, '0')}.${deadline.minute.toString().padLeft(2, '0')}';

    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Solid white disc with a soft 3D bottom edge (Duolingo touch).
          Container(
            width: _size,
            height: _size,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.border,
                  blurRadius: 0,
                  offset: Offset(0, 6),
                ),
              ],
            ),
          ),
          SizedBox(
            width: _size - 28,
            height: _size - 28,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: controller.progress),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOut,
              builder: (context, value, _) => CustomPaint(
                painter: _RingPainter(
                  progress: value,
                  color: _levelColor(level),
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _timerText(controller.remaining),
                style: AppTextStyles.largeTitle.copyWith(
                  fontSize: 46,
                  height: 1.05,
                  letterSpacing: -1.2,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: level == CountdownLevel.expired
                      ? AppColors.slate
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                level == CountdownLevel.expired
                    ? 'berakhir $clock'
                    : 'sampai $clock',
                style: AppTextStyles.caption.copyWith(fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// "24:35" under an hour, "1:24:35" above.
  String _timerText(Duration d) {
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  static const double _stroke = 16;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(_stroke / 2);

    final track = Paint()
      ..color = AppColors.neutralButton
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, track);

    if (progress <= 0) return;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _stroke;
    canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * progress, false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.level, required this.message});

  final CountdownLevel level;
  final String message;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, icon) = switch (level) {
      CountdownLevel.normal => (
        AppColors.primarySoft,
        AppColors.primaryDeep,
        Icons.check_circle_rounded,
      ),
      CountdownLevel.warning => (
        AppColors.amberSoft,
        AppColors.amberDark,
        Icons.directions_walk_rounded,
      ),
      CountdownLevel.critical => (
        AppColors.dangerSoft,
        AppColors.dangerDark,
        Icons.priority_high_rounded,
      ),
      CountdownLevel.expired => (
        AppColors.neutralButton,
        AppColors.textSecondary,
        Icons.timer_off_rounded,
      ),
    };

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: foreground),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.badge.copyWith(
                  fontSize: 13,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Cards
// ─────────────────────────────────────────────────────────────────────────────

class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.code, required this.muted});

  final String code;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tunjukkan ke petugas',
                  style: AppTextStyles.caption.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  code,
                  style: AppTextStyles.largeTitle.copyWith(
                    fontSize: 28,
                    letterSpacing: 1.5,
                    color: muted ? AppColors.slate : AppColors.textPrimary,
                    decoration: muted ? TextDecoration.lineThrough : null,
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Salin kode',
            child: Material(
              color: AppColors.neutralButton,
              borderRadius: BorderRadius.circular(AppRadius.r12),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.r12),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: code));
                  AppSnackBar.show(
                    context,
                    AppSnackBar.create(
                      content: const Text('Kode klaim disalin'),
                    ),
                  );
                },
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.copy_rounded,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickupCard extends StatelessWidget {
  const _PickupCard({
    required this.listingName,
    required this.pickupPointName,
    required this.merchantName,
  });

  final String listingName;
  final String pickupPointName;
  final String? merchantName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: Column(
        children: [
          _Row(
            icon: Icons.restaurant_rounded,
            label: 'Makanan',
            value: listingName,
          ),
          if (merchantName != null && merchantName!.isNotEmpty) ...[
            const _Divider(),
            _Row(
              icon: Icons.storefront_rounded,
              label: 'Donatur',
              value: merchantName!,
            ),
          ],
          const _Divider(),
          _Row(
            icon: Icons.location_on_rounded,
            label: 'Ambil di',
            value: pickupPointName.isEmpty
                ? 'Titik pengambilan'
                : pickupPointName,
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.neutralButton,
            borderRadius: BorderRadius.circular(AppRadius.r12),
          ),
          child: Icon(icon, size: 18, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.caption),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 48, top: 12, bottom: 12),
      child: Divider(height: 1, thickness: 1, color: AppColors.border),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom action
// ─────────────────────────────────────────────────────────────────────────────

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.expired,
    required this.onRoute,
    required this.onBack,
  });

  final bool expired;
  final VoidCallback? onRoute;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final showRoute = !expired && onRoute != null;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: showRoute
              ? ChunkyButton(
                  label: 'Lihat rute',
                  height: 54,
                  borderRadius: AppRadius.r14,
                  icon: const Icon(
                    Icons.directions_walk_rounded,
                    size: 20,
                    color: AppColors.surface,
                  ),
                  onTap: onRoute,
                )
              : ChunkyButton(
                  label: 'Kembali',
                  variant: ChunkyButtonVariant.neutral,
                  height: 54,
                  borderRadius: AppRadius.r14,
                  onTap: onBack,
                ),
        ),
      ),
    );
  }
}
