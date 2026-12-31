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
import '../../widgets/ui.dart';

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
    final fields = [
      (_waistCtrl, l.waistCm),
      (_chestCtrl, l.chestCm),
      (_armCtrl, l.armCm),
      (_thighCtrl, l.thighCm),
      (_glutesCtrl, l.glutesCm),
      (_calvesCtrl, l.calvesCm),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        SectionLabel(l.bodyMeasurements),
        for (var i = 0; i < fields.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _field(fields[i])),
                const SizedBox(width: 8),
                Expanded(child: _field(fields[i + 1])),
              ],
            ),
          ),
        SectionLabel(l.photos),
        Row(
          children: [
            Expanded(child: _photo(l.front, _frontPhotoPath, isFront: true)),
            const SizedBox(width: 8),
            Expanded(child: _photo(l.back, _backPhotoPath, isFront: false)),
          ],
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _saveMeasurements,
          child: Text(l.saveMeasurements),
        ),
      ],
    );
  }

  Widget _field((TextEditingController, String) field) => TextFormField(
    controller: field.$1,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [numberInputFormatter],
    decoration: InputDecoration(labelText: field.$2),
    autovalidateMode: AutovalidateMode.onUnfocus,
    validator: optionalNumberValidator(AppLocalizations.of(context)),
  );

  Widget _photo(String label, String? stored, {required bool isFront}) {
    final dir = _photosDir;
    final photo = dir == null || stored == null
        ? null
        : PhotoStore.resolve(dir, stored);
    final exists = photo != null && photo.existsSync();
    return Semantics(
      button: true,
      label: '${AppLocalizations.of(context).photos}: $label',
      excludeSemantics: true,
      onTap: () => _pickPhoto(isFront),
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: Panel(
          padding: EdgeInsets.zero,
          onTap: () => _pickPhoto(isFront),
          child: exists
              ? Image.file(photo, fit: BoxFit.cover)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.add_a_photo_outlined,
                      size: 24,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _pickPhoto(bool isFront) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
    );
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
      showMessage(context, l.invalidNumber);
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

    showMessage(context, l.measurementsSaved);
  }
}
