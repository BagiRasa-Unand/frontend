import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum AppSnackBarTone { success, error, info }

abstract final class AppSnackBar {
  static OverlayEntry? _entry;

  static SnackBar create({
    required Widget content,
    Duration duration = const Duration(seconds: 4),
    SnackBarAction? action,
    AppSnackBarTone tone = AppSnackBarTone.success,
  }) {
    return SnackBar(
      content: _AppSnackBarContent(content: content, tone: tone),
      duration: duration,
      action: action,
      behavior: SnackBarBehavior.floating,
      backgroundColor: switch (tone) {
        AppSnackBarTone.error => AppColors.danger,
        AppSnackBarTone.success || AppSnackBarTone.info => AppColors.primary,
      },
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      dismissDirection: DismissDirection.horizontal,
    );
  }

  static void show(BuildContext context, SnackBar snackBar) {
    final overlay = Overlay.of(context, rootOverlay: true);
    hideCurrent();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: _OverlaySnackBar(
                  snackBar: snackBar,
                  onDismiss: () => _hide(entry),
                  onUnmounted: () => _onUnmounted(entry),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }

  static void hideCurrent() {
    final entry = _entry;
    _entry = null;
    if (entry == null) return;
    entry.remove();
    entry.dispose();
  }

  static void _hide(OverlayEntry entry) {
    if (identical(_entry, entry)) hideCurrent();
  }

  static void _onUnmounted(OverlayEntry entry) {
    if (identical(_entry, entry)) _entry = null;
  }
}

class _OverlaySnackBar extends StatefulWidget {
  const _OverlaySnackBar({
    required this.snackBar,
    required this.onDismiss,
    required this.onUnmounted,
  });

  final SnackBar snackBar;
  final VoidCallback onDismiss;
  final VoidCallback onUnmounted;

  @override
  State<_OverlaySnackBar> createState() => _OverlaySnackBarState();
}

class _OverlaySnackBarState extends State<_OverlaySnackBar> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.snackBar.duration > Duration.zero) {
      _timer = Timer(widget.snackBar.duration, widget.onDismiss);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.onUnmounted();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snackBar = widget.snackBar;
    final action = snackBar.action;
    final content = Material(
      color: snackBar.backgroundColor,
      elevation: snackBar.elevation ?? 0,
      shape: snackBar.shape,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: snackBar.padding ?? const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(child: snackBar.content),
            if (action != null) ...[
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  widget.onDismiss();
                  action.onPressed();
                },
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: Text(action.label),
              ),
            ],
          ],
        ),
      ),
    );

    return Dismissible(
      key: ObjectKey(snackBar),
      direction: snackBar.dismissDirection ?? DismissDirection.horizontal,
      onDismissed: (_) => widget.onDismiss(),
      child: content,
    );
  }
}

class _AppSnackBarContent extends StatelessWidget {
  const _AppSnackBarContent({required this.content, required this.tone});

  final Widget content;
  final AppSnackBarTone tone;

  @override
  Widget build(BuildContext context) {
    final icon = switch (tone) {
      AppSnackBarTone.success => Icons.check_rounded,
      AppSnackBarTone.error => Icons.close_rounded,
      AppSnackBarTone.info => Icons.info_outline_rounded,
    };

    return Row(
      children: [
        SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 24, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DefaultTextStyle.merge(
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
            child: content,
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          onPressed: AppSnackBar.hideCurrent,
          tooltip: 'Tutup notifikasi',
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          padding: EdgeInsets.zero,
          icon: const Icon(
            Icons.close_rounded,
            color: Colors.white70,
            size: 22,
          ),
        ),
      ],
    );
  }
}
