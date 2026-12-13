import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../donasi/presentation/widgets/photo_source_sheet.dart';
import '../data/pickup_point.dart';
import '../data/pickup_point_repository.dart';
import '../logic/pickup_point_form_notifier.dart';
import 'location_gate_view.dart';
import 'manual_location_picker_screen.dart';

/// Form Titik Pengambilan — grouped sections (iOS Settings style):
/// location, details, hours, note, photo, status. One save button.
class PickupPointFormScreen extends StatelessWidget {
  const PickupPointFormScreen({super.key, this.point});

  /// null = create mode, non-null = edit mode.
  final PickupPoint? point;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PickupPointFormNotifier(point: point),
      child: const _FormBody(),
    );
  }
}

class _FormBody extends StatefulWidget {
  const _FormBody();

  @override
  State<_FormBody> createState() => _FormBodyState();
}

class _FormBodyState extends State<_FormBody> {
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _note;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final n = context.read<PickupPointFormNotifier>();
    _name = TextEditingController(text: n.name);
    _address = TextEditingController(text: n.address);
    _note = TextEditingController(text: n.note);
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _note.dispose();
    super.dispose();
  }

  PickupPointFormNotifier get _notifier =>
      context.read<PickupPointFormNotifier>();

  Future<void> _useMyLocation() async {
    final result = await ensureLocation(context, allowManual: true);
    if (!result.cancelled && result.position != null) {
      _notifier.setPin(result.position!.latitude, result.position!.longitude);
    }
  }

  Future<void> _pickOnMap() async {
    final n = _notifier;
    final current = n.latitude != null && n.longitude != null
        ? LatLng(n.latitude!, n.longitude!)
        : null;
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => ManualLocationPickerScreen(initialPosition: current),
      ),
    );
    if (picked != null) n.setPin(picked.latitude, picked.longitude);
  }

  Future<void> _pickPhoto() async {
    final source = await showPhotoSourceSheet(
      context,
      title: 'Tambah foto lokasi',
    );
    if (source == null) return;
    try {
      final image = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (image != null && mounted) _notifier.setPhotoPath(image.path);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        AppSnackBar.create(
          content: const Text('Gagal memilih foto'),
          tone: AppSnackBarTone.error,
        ),
      );
    }
  }

  Future<void> _selectTime({required bool isOpen}) async {
    final n = _notifier;
    final parts = (isOpen ? n.openTime : n.closeTime).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts.first) ?? 12,
        minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
      ),
    );
    if (picked == null) return;
    isOpen ? n.setOpenTime(picked) : n.setCloseTime(picked);
  }

  Widget _photoPreview(String path) {
    if (path.startsWith('assets/')) return Image.asset(path, fit: BoxFit.cover);
    if (kIsWeb) return Image.network(path, fit: BoxFit.cover);
    return Image.file(File(path), fit: BoxFit.cover);
  }

  void _save() {
    final n = _notifier;
    if (!n.validate()) return;
    n.save(context.read<PickupPointRepository>());
    AppSnackBar.show(
      context,
      AppSnackBar.create(content: const Text('Titik pengambilan disimpan')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final n = context.watch<PickupPointFormNotifier>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            FormTopBar(
              title: n.isEdit ? 'Ubah titik' : 'Titik baru',
              onBack: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: 20),
            FormSection(
              title: 'Lokasi',
              error: n.pinError,
              child: _LocationCard(
                latitude: n.latitude,
                longitude: n.longitude,
                onUseMyLocation: _useMyLocation,
                onPickOnMap: _pickOnMap,
              ),
            ),
            FormSection(
              title: 'Detail',
              child: FormGroup(
                children: [
                  FormTextRow(
                    label: 'Nama',
                    hint: 'Contoh: Kantin FTI, Stan 4',
                    controller: _name,
                    onChanged: n.setName,
                    error: n.nameError,
                  ),
                  FormTextRow(
                    label: 'Alamat',
                    hint: 'Gedung, lantai, dan patokan',
                    controller: _address,
                    onChanged: n.setAddress,
                    error: n.addressError,
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            FormSection(
              title: 'Jam operasional',
              error: n.timeError,
              child: FormGroup(
                children: [
                  FormValueRow(
                    label: 'Buka',
                    value: _clock(n.openTime),
                    hasError: n.timeError != null,
                    onTap: () => _selectTime(isOpen: true),
                  ),
                  FormValueRow(
                    label: 'Tutup',
                    value: _clock(n.closeTime),
                    hasError: n.timeError != null,
                    onTap: () => _selectTime(isOpen: false),
                  ),
                ],
              ),
            ),
            FormSection(
              title: 'Catatan',
              trailing: 'Opsional',
              child: FormGroup(
                children: [
                  FormTextRow(
                    hint: 'Contoh: masuk lewat pintu barat, samping kasir',
                    controller: _note,
                    onChanged: n.setNote,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            FormSection(
              title: 'Foto',
              trailing: 'Opsional',
              child: FormPhotoTile(
                emptyLabel: 'Tambah foto lokasi',
                preview: n.photoPath == null
                    ? null
                    : _photoPreview(n.photoPath!),
                onPick: _pickPhoto,
                onRemove: () => n.setPhotoPath(null),
              ),
            ),
            FormGroup(
              children: [
                _SwitchRow(
                  title: 'Aktifkan sekarang',
                  subtitle: 'Langsung bisa dipilih saat membuat donasi',
                  value: n.autoActivate,
                  onChanged: (_) => n.toggleAutoActivate(),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: ChunkyButton(
              label: n.isEdit ? 'Simpan perubahan' : 'Simpan titik',
              height: 54,
              borderRadius: AppRadius.r14,
              onTap: _save,
            ),
          ),
        ),
      ),
    );
  }

  /// "13:00" → "13.00"
  String _clock(String hhmm) => hhmm.replaceAll(':', '.');
}

// ─────────────────────────────────────────────────────────────────────────────
// Status switch
// ─────────────────────────────────────────────────────────────────────────────

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.body.copyWith(fontSize: 16)),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.toggleInactive,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Location
// ─────────────────────────────────────────────────────────────────────────────

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.latitude,
    required this.longitude,
    required this.onUseMyLocation,
    required this.onPickOnMap,
  });

  final double? latitude;
  final double? longitude;
  final VoidCallback onUseMyLocation;
  final VoidCallback onPickOnMap;

  @override
  Widget build(BuildContext context) {
    final hasPin = latitude != null && longitude != null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.r12),
            child: SizedBox(
              height: 150,
              child: hasPin
                  ? _PinMap(
                      point: LatLng(latitude!, longitude!),
                      onTap: onPickOnMap,
                    )
                  : _EmptyMap(onTap: onPickOnMap),
            ),
          ),
          if (hasPin)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(
                '${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 13,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ChunkyButton(
                  label: 'Lokasi saya',
                  variant: ChunkyButtonVariant.neutral,
                  height: 44,
                  edge: 3,
                  borderRadius: AppRadius.r12,
                  icon: const Icon(
                    Icons.my_location_rounded,
                    size: 17,
                    color: AppColors.textPrimary,
                  ),
                  onTap: onUseMyLocation,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChunkyButton(
                  label: hasPin ? 'Ubah di peta' : 'Pilih di peta',
                  variant: ChunkyButtonVariant.neutral,
                  height: 44,
                  edge: 3,
                  borderRadius: AppRadius.r12,
                  icon: const Icon(
                    Icons.map_outlined,
                    size: 17,
                    color: AppColors.textPrimary,
                  ),
                  onTap: onPickOnMap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PinMap extends StatelessWidget {
  const _PinMap({required this.point, required this.onTap});

  final LatLng point;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          key: ValueKey(point),
          options: MapOptions(
            initialCenter: point,
            initialZoom: 16.5,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
            onTap: (_, _) => onTap(),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.bagirasa.unand',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: point,
                  width: 36,
                  height: 36,
                  alignment: Alignment.topCenter,
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: AppColors.primary,
                    size: 36,
                  ),
                ),
              ],
            ),
          ],
        ),
        Positioned(
          right: 6,
          bottom: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(AppRadius.r4),
            ),
            child: Text(
              '© OpenStreetMap contributors',
              style: AppTextStyles.caption.copyWith(fontSize: 9, height: 1.3),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyMap extends StatelessWidget {
  const _EmptyMap({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.neutralButton,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.add_location_alt_outlined,
                size: 32,
                color: AppColors.slate,
              ),
              const SizedBox(height: 6),
              Text(
                'Belum ada titik',
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
