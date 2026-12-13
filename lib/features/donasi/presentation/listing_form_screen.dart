import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../lokasi/data/pickup_point.dart';
import '../../lokasi/data/pickup_point_repository.dart';
import '../../lokasi/presentation/pickup_point_form_screen.dart';
import '../data/food_listing.dart';
import '../data/food_listing_repository.dart';
import '../logic/listing_form_controller.dart';
import 'widgets/food_photo.dart';
import 'widgets/photo_source_sheet.dart';

/// Form Tambah/Ubah Donasi — grouped sections like Form Titik Pengambilan:
/// photo, name & notes, type, portions, deadline, pickup point, one save.
class ListingFormScreen extends StatelessWidget {
  const ListingFormScreen({super.key, this.listing});

  final FoodListing? listing;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ListingFormController(listing: listing),
      child: const _ListingFormBody(),
    );
  }
}

class _ListingFormBody extends StatefulWidget {
  const _ListingFormBody();

  @override
  State<_ListingFormBody> createState() => _ListingFormBodyState();
}

class _ListingFormBodyState extends State<_ListingFormBody> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final c = context.read<ListingFormController>();
    _name = TextEditingController(text: c.name);
    _description = TextEditingController(text: c.description);
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  ListingFormController get _controller =>
      context.read<ListingFormController>();

  Future<void> _pickPhoto() async {
    final source = await showPhotoSourceSheet(
      context,
      title: 'Tambah foto makanan',
    );
    if (source == null || !mounted) return;
    final controller = _controller;
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      if (await picked.length() > 5 * 1024 * 1024) {
        _showMessage('Ukuran foto maksimal 5 MB.');
        return;
      }
      final extension = picked.name.split('.').last.toLowerCase();
      final mimeType = picked.mimeType?.toLowerCase();
      final supported =
          ['jpg', 'jpeg', 'png'].contains(extension) ||
          mimeType == 'image/jpeg' ||
          mimeType == 'image/png';
      if (!supported) {
        _showMessage('Format foto harus JPG atau PNG.');
        return;
      }

      controller.setPhotoPath(
        kIsWeb
            ? 'data:${mimeType ?? 'image/jpeg'};base64,${base64Encode(await picked.readAsBytes())}'
            : picked.path,
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        source == ImageSource.camera
            ? 'Tidak bisa mengakses kamera.'
            : 'Tidak bisa membuka galeri.',
      );
    }
  }

  void _showMessage(String message) {
    AppSnackBar.show(
      context,
      AppSnackBar.create(content: Text(message), tone: AppSnackBarTone.error),
    );
  }

  Future<void> _pickDeadline() async {
    final controller = _controller;
    final now = DateTime.now();
    final current = controller.expiresAt ?? now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: current.isBefore(now) ? now : current,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    controller.setExpiresAt(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  void _save() {
    final controller = _controller;
    if (!controller.validate(DateTime.now())) return;
    controller.save(context.read<FoodListingRepository>());
    AppSnackBar.show(
      context,
      AppSnackBar.create(
        content: Text(
          controller.isEdit ? 'Perubahan disimpan' : 'Donasi dibagikan',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ListingFormController>();
    // Only active points can take new donations (see "Aktifkan sekarang" on
    // the pickup point form); keep the current one when editing.
    final points = context
        .watch<PickupPointRepository>()
        .getAll()
        .where(
          (p) => p.status == PickupPointStatus.aktif || p.id == c.pickupPointId,
        )
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            FormTopBar(
              title: c.isEdit ? 'Ubah donasi' : 'Donasi baru',
              onBack: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: 20),
            FormSection(
              title: 'Foto',
              trailing: 'Opsional',
              child: FormPhotoTile(
                emptyLabel: 'Tambah foto makanan',
                preview: c.photoPath == null
                    ? null
                    : buildFoodPhoto(
                        c.photoPath!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                onPick: _pickPhoto,
                onRemove: () => c.setPhotoPath(null),
              ),
            ),
            FormSection(
              title: 'Makanan',
              child: FormGroup(
                children: [
                  FormTextRow(
                    label: 'Nama',
                    hint: 'Contoh: Nasi kotak ayam penyet',
                    controller: _name,
                    onChanged: c.setName,
                    error: c.nameError,
                  ),
                  FormTextRow(
                    label: 'Catatan (opsional)',
                    hint: 'Contoh: bawa wadah sendiri, ambil di kasir',
                    controller: _description,
                    onChanged: c.setDescription,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            FormSection(
              title: 'Jenis',
              error: c.foodTypeError,
              child: _FoodTypeGrid(
                selected: c.foodType,
                onSelect: c.setFoodType,
              ),
            ),
            FormSection(
              title: 'Jumlah porsi',
              error: c.quantityError,
              child: _QuantityCard(controller: c),
            ),
            FormSection(
              title: 'Batas ambil',
              error: c.expiresAtError,
              child: FormGroup(
                children: [
                  FormValueRow(
                    label: 'Ambil sebelum',
                    value: c.expiresAt == null
                        ? 'Pilih waktu'
                        : _deadlineText(c.expiresAt!),
                    placeholder: c.expiresAt == null,
                    hasError: c.expiresAtError != null,
                    onTap: _pickDeadline,
                  ),
                ],
              ),
            ),
            FormSection(
              title: 'Titik pengambilan',
              error: c.pickupPointError,
              child: _PickupPointPicker(
                points: points,
                selectedId: c.pickupPointId,
                onSelect: c.setPickupPoint,
                onAdd: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PickupPointFormScreen(),
                  ),
                ),
              ),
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
              label: c.isEdit ? 'Simpan perubahan' : 'Bagikan donasi',
              height: 54,
              borderRadius: AppRadius.r14,
              onTap: _save,
            ),
          ),
        ),
      ),
    );
  }

  String _deadlineText(DateTime value) {
    final now = DateTime.now();
    final time =
        '${value.hour.toString().padLeft(2, '0')}.${value.minute.toString().padLeft(2, '0')}';
    bool sameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;
    if (sameDay(value, now)) return 'Hari ini, $time';
    if (sameDay(value, now.add(const Duration(days: 1)))) return 'Besok, $time';
    return '${value.day}/${value.month}, $time';
  }
}

/// 2×2 Duolingo-style tiles; the selected one is green with a 3D edge.
class _FoodTypeGrid extends StatelessWidget {
  const _FoodTypeGrid({required this.selected, required this.onSelect});

  final FoodType? selected;
  final ValueChanged<FoodType> onSelect;

  static const Map<FoodType, (String, String, IconData)> _types = {
    FoodType.makananBerat: (
      'Makanan berat',
      'Nasi, lauk, mie',
      Icons.lunch_dining_rounded,
    ),
    FoodType.camilan: (
      'Camilan',
      'Kue, roti, gorengan',
      Icons.bakery_dining_rounded,
    ),
    FoodType.minuman: ('Minuman', 'Jus, teh, kopi', Icons.local_cafe_rounded),
    FoodType.lainnya: ('Lainnya', 'Buah, bahan segar', Icons.category_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final entries = _types.entries.toList();
    return Column(
      children: [
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: 10),
          Row(
            children: [
              for (var col = 0; col < 2; col++) ...[
                if (col > 0) const SizedBox(width: 10),
                Expanded(
                  child: _TypeTile(
                    label: entries[row * 2 + col].value.$1,
                    hint: entries[row * 2 + col].value.$2,
                    icon: entries[row * 2 + col].value.$3,
                    selected: selected == entries[row * 2 + col].key,
                    onTap: () => onSelect(entries[row * 2 + col].key),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({
    required this.label,
    required this.hint,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String hint;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(bottom: 3),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.r16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.surface,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: selected ? AppColors.primaryDark : AppColors.border,
              blurRadius: 0,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: selected ? AppColors.primaryDeep : AppColors.slate,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? AppColors.primaryDeep
                          : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(fontSize: 12),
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

class _QuantityCard extends StatelessWidget {
  const _QuantityCard({required this.controller});

  final ListingFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundStepButton(
                icon: Icons.remove_rounded,
                tooltip: 'Kurangi',
                enabled: c.quantityTotal > c.minimumQuantity,
                onTap: c.decreaseQuantity,
              ),
              SizedBox(
                width: 110,
                child: Text(
                  '${c.quantityTotal}',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.largeTitle.copyWith(
                    fontSize: 44,
                    height: 1,
                  ),
                ),
              ),
              _RoundStepButton(
                icon: Icons.add_rounded,
                tooltip: 'Tambah',
                enabled: c.quantityTotal < 999,
                onTap: c.increaseQuantity,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            c.isEdit && c.claimedQuantity > 0
                ? '${c.claimedQuantity} porsi sudah diklaim, jadi minimal ${c.minimumQuantity}.'
                : 'porsi',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// Round outlined button with a solid bottom edge that presses down.
class _RoundStepButton extends StatefulWidget {
  const _RoundStepButton({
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
  State<_RoundStepButton> createState() => _RoundStepButtonState();
}

class _RoundStepButtonState extends State<_RoundStepButton> {
  static const double _edge = 3;
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.enabled) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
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
            color: widget.enabled ? AppColors.textPrimary : AppColors.border,
          ),
        ),
      ),
    );
  }
}

/// Pickup points as a single-choice list with a checkmark, plus "add new".
class _PickupPointPicker extends StatelessWidget {
  const _PickupPointPicker({
    required this.points,
    required this.selectedId,
    required this.onSelect,
    required this.onAdd,
  });

  final List<PickupPoint> points;
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return FormGroup(
      dividerIndent: 52,
      children: [
        for (final point in points)
          InkWell(
            onTap: () => onSelect(point.id),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Icon(
                    selectedId == point.id
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 22,
                    color: selectedId == point.id
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          point.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitle.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          point.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        InkWell(
          onTap: onAdd,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                const Icon(
                  Icons.add_circle_outline_rounded,
                  size: 22,
                  color: AppColors.primaryDeep,
                ),
                const SizedBox(width: 14),
                Text(
                  'Tambah titik baru',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDeep,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
