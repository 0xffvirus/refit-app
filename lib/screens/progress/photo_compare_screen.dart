import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/body_measurement.dart';
import '../../providers/fitness_provider.dart';
import '../../services/photo_store.dart';
import '../../utils/app_theme.dart';
import '../../widgets/ui.dart';

/// Progress photos of two weeks next to each other.
class PhotoCompareScreen extends StatefulWidget {
  const PhotoCompareScreen({super.key});

  @override
  State<PhotoCompareScreen> createState() => _PhotoCompareScreenState();
}

class _PhotoCompareScreenState extends State<PhotoCompareScreen> {
  bool _front = true;
  // By side, oldest first. Null while loading.
  Map<bool, List<(DateTime, File)>>? _photos;
  int _before = 0;
  int? _after; // the latest unless another is picked

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final provider = context.read<FitnessProvider>();
    final all = await provider.fetchAllMeasurementsForComparison();
    final directory = await PhotoStore.directory();
    final weeks = {for (final w in provider.weeks) w.id: w.startDate};
    List<(DateTime, File)> photos(String? Function(BodyMeasurement) path) => [
      for (final m in all)
        if ((path(m), weeks[m.weekId]) case (final stored?, final date?))
          if (PhotoStore.resolve(directory, stored) case final file
              when file.existsSync())
            (date, file),
    ];
    if (!mounted) return;
    setState(
      () => _photos = {
        true: photos((m) => m.frontPhotoPath),
        false: photos((m) => m.backPhotoPath),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final photos = _photos?[_front];
    final after = _after ?? (photos?.length ?? 1) - 1;
    return Scaffold(
      appBar: AppBar(title: Text(l.comparePhotos)),
      body: photos == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Row(
                  children: [
                    for (final (front, label) in [
                      (true, l.front),
                      (false, l.back),
                    ]) ...[
                      if (!front) const SizedBox(width: 8),
                      Expanded(
                        child: Choice(
                          label: label,
                          selected: _front == front,
                          onTap: () => setState(() {
                            _front = front;
                            _before = 0;
                            _after = null;
                          }),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                if (photos.length < 2)
                  Panel(
                    child: Text(
                      l.needTwoPhotos,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _photo(
                          l.before,
                          photos,
                          _before,
                          (i) => _before = i,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _photo(
                          l.after,
                          photos,
                          after,
                          (i) => _after = i,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
    );
  }

  Widget _photo(
    String label,
    List<(DateTime, File)> photos,
    int index,
    void Function(int) onPick,
  ) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 3 / 4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              photos[index].$2,
              fit: BoxFit.cover,
              semanticLabel: '$label ${l.longDate(photos[index].$1)}',
            ),
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          key: ValueKey((_front, label)),
          initialValue: index,
          isExpanded: true,
          dropdownColor: AppColors.surfaceLight,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final (i, (date, _)) in photos.indexed)
              DropdownMenuItem(
                value: i,
                child: Text('${date.day}/${date.month}/${date.year}'),
              ),
          ],
          onChanged: (i) => setState(() => onPick(i!)),
        ),
      ],
    );
  }
}
