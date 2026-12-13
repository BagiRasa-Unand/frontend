import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../main.dart';
import '../../donasi/data/food_listing_repository.dart';
import '../../donasi/presentation/listing_detail_screen.dart';
import '../../klaim/data/claim_repository.dart';
import '../../klaim/presentation/claim_detail_screen.dart';
import '../data/app_notification.dart';
import '../data/notification_repository.dart';

enum _NotificationFilter { semua, newListing, claimStatus, reminder }

/// Notifikasi — unread first, then earlier messages, in quiet grouped lists.
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  _NotificationFilter _filter = _NotificationFilter.semua;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationRepository>().fetchFromApi(silent: true);
      }
    });
  }

  static const Map<_NotificationFilter, String> _filterLabels = {
    _NotificationFilter.semua: 'Semua',
    _NotificationFilter.newListing: 'Donasi baru',
    _NotificationFilter.claimStatus: 'Status klaim',
    _NotificationFilter.reminder: 'Pengingat',
  };

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<NotificationRepository>();
    final items = repository.getAll().where(_matchesFilter).toList();
    final unread = items.where((n) => !n.isRead).toList();
    final earlier = items.where((n) => n.isRead).toList();
    final unreadTotal = repository.unreadCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Stack(
                children: [
                  FormTopBar(
                    title: '',
                    onBack: () => Navigator.of(context).pop(),
                  ),
                  Positioned(
                    right: 0,
                    top: 2,
                    child: Tooltip(
                      message: 'Info push notifikasi',
                      child: Material(
                        color: AppColors.surface,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => _showPushInfo(context),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.info_outline_rounded,
                              size: 22,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: repository.fetchFromApi,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Notifikasi',
                                style: AppTextStyles.largeTitle,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                unreadTotal == 0
                                    ? 'Semua sudah dibaca'
                                    : '$unreadTotal belum dibaca',
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (unreadTotal > 0)
                          TextButton(
                            onPressed: repository.markAllRead,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primaryDeep,
                            ),
                            child: Text(
                              'Tandai dibaca',
                              style: AppTextStyles.body.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDeep,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        children: [
                          for (final entry in _filterLabels.entries)
                            _FilterChip(
                              label: entry.value,
                              selected: _filter == entry.key,
                              onTap: () => setState(() => _filter = entry.key),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (items.isEmpty)
                      _EmptyNotifications(
                        filtered: _filter != _NotificationFilter.semua,
                      )
                    else ...[
                      if (unread.isNotEmpty)
                        FormSection(
                          title: 'Baru',
                          child: _NotificationGroup(
                            items: unread,
                            onTap: _open,
                          ),
                        ),
                      if (earlier.isNotEmpty)
                        FormSection(
                          title: 'Sebelumnya',
                          child: _NotificationGroup(
                            items: earlier,
                            onTap: _open,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _matchesFilter(AppNotification n) => switch (_filter) {
    _NotificationFilter.semua => true,
    _NotificationFilter.newListing => n.type == AppNotificationType.newListing,
    _NotificationFilter.claimStatus =>
      n.type == AppNotificationType.claimStatus,
    _NotificationFilter.reminder => n.type == AppNotificationType.reminder,
  };

  void _open(AppNotification notification) {
    context.read<NotificationRepository>().markRead(notification.id);
    final refId = notification.refId;
    if (refId == null) return;
    if (notification.type == AppNotificationType.newListing) {
      final listing = context.read<FoodListingRepository>().getById(refId);
      if (listing == null) {
        AppSnackBar.show(
          context,
          AppSnackBar.create(
            content: const Text('Donasi sudah tidak tersedia'),
            tone: AppSnackBarTone.error,
          ),
        );
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ListingDetailScreen(listingId: listing.id),
        ),
      );
      return;
    }

    if (context.read<ClaimRepository>().getById(refId) == null) {
      AppSnackBar.show(
        context,
        AppSnackBar.create(
          content: const Text('Klaim tidak ditemukan'),
          tone: AppSnackBarTone.error,
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ClaimDetailScreen(claimId: refId)),
    );
  }

  void _showPushInfo(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.r28),
        ),
      ),
      builder: (_) => const _PushInfoSheet(),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.textPrimary : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              label,
              style: AppTextStyles.chip.copyWith(
                fontSize: 13,
                color: selected ? AppColors.surface : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationGroup extends StatelessWidget {
  const _NotificationGroup({required this.items, required this.onTap});

  final List<AppNotification> items;
  final ValueChanged<AppNotification> onTap;

  @override
  Widget build(BuildContext context) {
    return FormGroup(
      dividerIndent: 68,
      children: [
        for (final n in items)
          _NotificationRow(notification: n, onTap: () => onTap(n)),
      ],
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    final (icon, bg, fg) = switch (notification.type) {
      AppNotificationType.newListing => (
        Icons.restaurant_rounded,
        AppColors.primarySoft,
        AppColors.primaryDeep,
      ),
      AppNotificationType.claimStatus => (
        Icons.receipt_long_rounded,
        AppColors.neutralButton,
        AppColors.textPrimary,
      ),
      AppNotificationType.reminder => (
        Icons.timer_rounded,
        AppColors.amberSoft,
        AppColors.amberDark,
      ),
    };

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(AppRadius.r12),
              ),
              child: Icon(icon, size: 20, color: fg),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.body.copyWith(
                            fontSize: 15,
                            height: 1.3,
                            fontWeight: unread
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _relativeTime(notification.createdAt),
                        style: AppTextStyles.caption.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                  if (notification.body.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      notification.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 14,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (unread)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(left: 10, top: 6),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _relativeTime(DateTime createdAt) {
    final d = DateTime.now().difference(createdAt);
    if (d.inMinutes < 1) return 'Baru saja';
    if (d.inHours < 1) return '${d.inMinutes} mnt';
    if (d.inDays < 1) return '${d.inHours} jam';
    return '${d.inDays} hari';
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
      child: Column(
        children: [
          Image.asset('assets/images/rasi_empty.png', width: 112, height: 112),
          const SizedBox(height: 16),
          Text(
            filtered ? 'Tidak ada di kategori ini' : 'Belum ada notifikasi',
            style: AppTextStyles.sectionTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            filtered
                ? 'Coba kategori lain.'
                : 'Kabar donasi baru dan status klaimmu akan muncul di sini.',
            style: AppTextStyles.caption.copyWith(fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Push (FCM) status and the device's Firebase Installation ID, kept out of
/// the main list but still reachable for testing from the Firebase Console.
class _PushInfoSheet extends StatelessWidget {
  const _PushInfoSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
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
            Text('Push notifikasi', style: AppTextStyles.sectionTitle),
            const SizedBox(height: 16),
            FormGroup(
              children: [
                ValueListenableBuilder<AuthorizationStatus?>(
                  valueListenable: notificationService.authorizationStatus,
                  builder: (context, status, _) => _InfoRow(
                    label: 'Izin',
                    value: switch (status) {
                      AuthorizationStatus.authorized => 'Diizinkan',
                      AuthorizationStatus.denied => 'Ditolak',
                      AuthorizationStatus.deniedPermanently =>
                        'Ditolak permanen',
                      AuthorizationStatus.provisional => 'Sementara',
                      AuthorizationStatus.notDetermined ||
                      null => 'Belum ditentukan',
                    },
                  ),
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: notificationService.installationId,
                  builder: (context, id, _) => _InfoRow(
                    label: 'Installation ID',
                    value: id ?? 'Belum terdaftar',
                    onCopy: id == null
                        ? null
                        : () async {
                            await Clipboard.setData(ClipboardData(text: id));
                            if (!context.mounted) return;
                            AppSnackBar.show(
                              context,
                              AppSnackBar.create(
                                content: const Text('Installation ID disalin'),
                              ),
                            );
                          },
                  ),
                ),
              ],
            ),
            ValueListenableBuilder<String?>(
              valueListenable: notificationService.statusNote,
              builder: (context, note, _) => note == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(
                        top: 10,
                        left: 4,
                        right: 4,
                      ),
                      child: Text(
                        note,
                        style: AppTextStyles.caption.copyWith(fontSize: 13),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.onCopy});

  final String label;
  final String value;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.caption.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  value,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (onCopy != null)
            IconButton(
              tooltip: 'Salin',
              onPressed: onCopy,
              icon: const Icon(
                Icons.copy_rounded,
                size: 20,
                color: AppColors.primaryDeep,
              ),
            ),
        ],
      ),
    );
  }
}
