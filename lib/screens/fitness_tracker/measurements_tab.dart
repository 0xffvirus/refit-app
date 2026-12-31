import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/fitness_week.dart';
import '../../providers/fitness_provider.dart';
import '../../services/photo_store.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/app_theme.dart';
import '../../utils/number_input.dart';

class MeasurementsTab extends StatefulWidget {
  final FitnessWeek week;

  const MeasurementsTab({super.key, required this.week});

  @override
  State<MeasurementsTab> createState() => _MeasurementsTabState();
}

class _MeasurementsTabState extends State<MeasurementsTab> {
  final _chestCtrl = TextEditingController();
  final _calvesCtrl = TextEditingController();
  final _waistCtrl = TextEditingController();
  final _glutesCtrl = TextEditingController();
  final _armCtrl = TextEditingController();
  final _thighCtrl = TextEditingController();
  String? _frontPhotoPath;
  String? _backPhotoPath;
  Directory? _photosDir;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    PhotoStore.directory().then((dir) {
      if (mounted) setState(() => _photosDir = dir);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      final m = context.read<FitnessProvider>().measurement;
      if (m != null) {
        _chestCtrl.text = m.chest.toStringAsFixed(1);
        _calvesCtrl.text = m.calves.toStringAsFixed(1);
        _waistCtrl.text = m.waist.toStringAsFixed(1);
        _glutesCtrl.text = m.glutes.toStringAsFixed(1);
        _armCtrl.text = m.arm.toStringAsFixed(1);
        _thighCtrl.text = m.thigh.toStringAsFixed(1);
        _frontPhotoPath = m.frontPhotoPath;
        _backPhotoPath = m.backPhotoPath;
      }
      _loaded = true;
    }
  }

  @override
  void dispose() {
    _chestCtrl.dispose();
    _calvesCtrl.dispose();
    _waistCtrl.dispose();
    _glutesCtrl.dispose();
    _armCtrl.dispose();
    _thighCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l.bodyMeasurements,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 16),
        _buildMeasurementField(_chestCtrl, l.chestCm),
        _buildMeasurementField(_calvesCtrl, l.calvesCm),
        _buildMeasurementField(_waistCtrl, l.waistCm),
        _buildMeasurementField(_glutesCtrl, l.glutesCm),
        _buildMeasurementField(_armCtrl, l.armCm),
        _buildMeasurementField(_thighCtrl, l.thighCm),
        const SizedBox(height: 24),
        Text(
          l.photos,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildPhotoCard(l.front, _frontPhotoPath, isfront: true)),
            const SizedBox(width: 12),
            Expanded(child: _buildPhotoCard(l.back, _backPhotoPath, isfront: false)),
          ],
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _saveMeasurements,
          icon: const Icon(Icons.save_rounded),
          label: Text(l.saveMeasurements),
        ),
      ],
    ),
    );
  }

  Widget _buildMeasurementField(TextEditingController ctrl, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        autovalidateMode: AutovalidateMode.onUnfocus,
        validator: optionalNumberValidator(AppLocalizations.of(context)),
      ),
    );
  }

  Widget _buildPhotoCard(String label, String? stored, {required bool isfront}) {
    final dir = _photosDir;
    final photo = dir == null || stored == null ? null : PhotoStore.resolve(dir, stored);
    return GestureDetector(
      onTap: () => _pickPhoto(isfront),
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: photo != null && photo.existsSync()
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(photo, fit: BoxFit.cover),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.7),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_a_photo_rounded, size: 36, color: AppColors.textTertiary),
                  const SizedBox(height: 8),
                  Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ],
              ),
      ),
    );
  }

  Future<void> _pickPhoto(bool isFront) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1200);
    if (image == null) return;

    final fileName = '${widget.week.id}_${isFront ? 'front' : 'back'}.jpg';
    final photo = PhotoStore.resolve(await PhotoStore.directory(), fileName);
    await File(image.path).copy(photo.path);
    // A new photo reuses the file name, so drop the old picture from the cache.
    await FileImage(photo).evict();
    if (!mounted) return;

    setState(() {
      if (isFront) {
        _frontPhotoPath = fileName;
      } else {
        _backPhotoPath = fileName;
      }
    });
  }

  void _saveMeasurements() {
    final l = AppLocalizations.of(context);
    double? read(TextEditingController ctrl) =>
        ctrl.text.trim().isEmpty ? 0 : parseNumber(ctrl.text);

    final chest = read(_chestCtrl);
    final calves = read(_calvesCtrl);
    final waist = read(_waistCtrl);
    final glutes = read(_glutesCtrl);
    final arm = read(_armCtrl);
    final thigh = read(_thighCtrl);
    if (chest == null ||
        calves == null ||
        waist == null ||
        glutes == null ||
        arm == null ||
        thigh == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.invalidNumber)));
      return;
    }

    context.read<FitnessProvider>().saveMeasurement(
      weekId: widget.week.id,
      chest: chest,
      calves: calves,
      waist: waist,
      glutes: glutes,
      arm: arm,
      thigh: thigh,
      frontPhotoPath: _frontPhotoPath,
      backPhotoPath: _backPhotoPath,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.measurementsSaved), duration: const Duration(seconds: 2)),
    );
  }
}
