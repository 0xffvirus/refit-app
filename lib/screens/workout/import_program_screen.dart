import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/program.dart';
import '../../providers/workout_provider.dart';
import '../../services/people.dart';
import '../../services/plus_service.dart';
import '../../services/refit_ai.dart';
import '../../utils/exercises.dart';
import '../../utils/png.dart';
import '../../utils/program_import.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../coach/coach_bits.dart';
import '../plus/ai_consent.dart';
import 'library_screen.dart';
import 'workout_bits.dart';

/// The code in what was typed or pasted, also in the middle of a message.
String? codeIn(String text) {
  final found = RegExp(
    r'(?<![A-Z0-9])([A-HJ-NP-Z2-9]{3}) ?([A-HJ-NP-Z2-9]{3})(?![A-Z0-9])',
  ).firstMatch(text);
  if (found != null) return '${found[1]}${found[2]}';
  final plain = text.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
  return plain.length == 6 ? plain : null;
}

/// Three ways to a program somebody else made.
class ImportProgramScreen extends StatefulWidget {
  const ImportProgramScreen({super.key});

  @override
  State<ImportProgramScreen> createState() => _ImportProgramScreenState();
}

class _ImportProgramScreenState extends State<ImportProgramScreen> {
  final _code = TextEditingController();
  bool _busy = false, _wrong = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _say(String text) {
    if (mounted) showMessage(context, text);
  }

  void _show(Program program, {String? code}) {
    if (mounted) open(context, _FoundScreen(program, code: code));
  }

  Future<void> _get() async {
    final l = AppLocalizations.of(context);
    final code = codeIn(_code.text);
    setState(() => _wrong = code == null);
    if (code == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    late final Program program;
    final there = await tryPeople(
      context,
      () async => program = await People.instance.getProgram(code),
      gone: l.programCodeGone,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (there) _show(program, code: code);
  }

  Future<void> _file() async {
    final l = AppLocalizations.of(context);
    final go = await showSheet<bool>(
      context,
      Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
              child: Text(
                l.fromHevyNote,
                style: const TextStyle(fontSize: 19, height: 1.35),
              ),
            ),
            BigButton(
              l.chooseFile,
              onPressed: () => Navigator.pop(sheet, true),
            ),
          ],
        ),
      ),
      title: l.fromHevy,
      world: World.calm,
    );
    if (go != true) return;
    try {
      // Not every phone knows what a CSV file is, so all can be chosen.
      final picked = await FilePicker.platform.pickFiles();
      final path = picked?.files.single.path;
      if (path == null) return;
      final text = utf8.decode(
        await File(path).readAsBytes(),
        allowMalformed: true,
      );
      final program = programOfWorkouts(text);
      program == null ? _say(l.noWorkoutsInFile) : _show(program);
    } catch (e) {
      debugPrint('File not read: $e');
      _say(l.noWorkoutsInFile);
    }
  }

  Future<void> _picture() async {
    final l = AppLocalizations.of(context);
    final List<Uint8List> pictures;
    try {
      final files = await ImagePicker().pickMultiImage(
        limit: 4,
        requestFullMetadata: false,
      );
      if (files.isEmpty) return;
      pictures = await _small([
        // Android can give back more than it was asked for.
        for (final file in files.take(4)) await file.readAsBytes(),
      ]);
    } catch (_) {
      return _say(l.photoFailed);
    }
    if (!mounted ||
        !await agreedToSend(
          context,
          what: 'program',
          explanation: l.aiConsentProgramBody,
        ) ||
        !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      final program = await RefitAi().readProgram(pictures, arabic: l.isArabic);
      program == null ? _say(l.noProgramInPicture) : _show(program);
    } on AiException catch (e) {
      if (mounted) showAiProblem(context, e.problem);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// As large as the server takes them together.
  static Future<List<Uint8List>> _small(List<Uint8List> files) async {
    for (var width = 900; ; width -= 150) {
      final pictures = [
        for (final file in files) await asPng(file, width: width),
      ];
      final size = pictures.fold(0, (sum, p) => sum + p.length);
      if (size < 2800000 || width <= 300) return pictures;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const world = World.move;
    return CoachPage(
      world: world,
      title: l.importProgram,
      children: [
        if (People.instance.available) ...[
          Headline(l.friendsCode, note: l.friendsCodeNote),
          TextField(
            controller: _code,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            enableSuggestions: false,
            maxLength: 300,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: 4,
              color: world.ink,
            ),
            cursorColor: world.ink,
            decoration: InputDecoration(
              counterText: '',
              hintText: l.codeHint,
              hintStyle: TextStyle(color: world.ink.withValues(alpha: 0.4)),
              filled: true,
              fillColor: world.light,
              errorText: _wrong ? l.codeWrong : null,
              errorStyle: TextStyle(color: world.ink, letterSpacing: 0),
            ),
            onSubmitted: (_) => _get(),
          ),
          const SizedBox(height: 8),
          BigButton(
            _busy ? l.oneMoment : l.getProgram,
            onPressed: _busy ? null : _get,
          ),
          const SizedBox(height: 14),
        ],
        Panel.rows(
          children: [
            ItemRow(
              art: 'clipboard',
              title: l.fromHevy,
              subtitle: l.fromHevyShort,
              onTap: _busy ? null : _file,
            ),
            if (PlusService.instance.hasAi)
              ItemRow(
                art: 'camera',
                title: l.fromPicture,
                subtitle: _busy ? l.oneMoment : l.fromPictureNote,
                onTap: _busy ? null : _picture,
              ),
          ],
        ),
      ],
    );
  }
}

/// The program that was found, to look at and put right before it is used.
class _FoundScreen extends StatefulWidget {
  final Program program;

  /// The one it came with, to report it.
  final String? code;

  const _FoundScreen(this.program, {this.code});

  @override
  State<_FoundScreen> createState() => _FoundScreenState();
}

class _FoundScreenState extends State<_FoundScreen> {
  late var _program = widget.program;

  Future<void> _swap(DayKind day, PlanItem item) async {
    final l = AppLocalizations.of(context);
    final key = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const LibraryScreen(pick: true),
      ),
    );
    if (key == null || !mounted) return;
    final items = _program.listOf(day);
    if (items.any((i) => i.exercise == key)) {
      return showMessage(context, l.alreadyInDay);
    }
    // Ten repetitions are no ten seconds.
    final same =
        exerciseOf(key).load.timed == exerciseOf(item.exercise).load.timed;
    final usual = PlanItem.of(key, linked: item.linked);
    setState(
      () => _program = _program.withList(day, [
        for (final i in items)
          i == item
              ? usual.copyWith(
                  sets: item.sets,
                  reps: same ? item.reps : null,
                  rest: item.rest,
                )
              : i,
      ]),
    );
  }

  Future<void> _report(String code) async {
    final l = AppLocalizations.of(context);
    final why = await askReport(context);
    if (why == null || !mounted) return;
    final done = await tryPeople(
      context,
      () => People.instance.reportProgram(code, why),
    );
    if (!done || !mounted) return;
    showMessage(context, l.reported);
    Navigator.pop(context);
  }

  Future<void> _use() async {
    final l = AppLocalizations.of(context);
    final provider = context.read<WorkoutProvider>();
    final undo = await provider.addProgram(_program);
    if (!mounted) return;
    showMessage(context, l.programSaved, onUndo: undo);
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final unknown = {
      for (final items in _program.lists.values)
        for (final i in items)
          if (!exercises.containsKey(i.exercise)) i.exercise,
    }.length;
    return CoachPage(
      world: World.night,
      title: l.importProgram,
      onMore: widget.code == null ? null : () => _report(widget.code!),
      foot: Foot(World.night, [
        Expanded(
          child: BigButton(
            l.useProgram,
            quiet: true,
            color: World.done.field,
            ink: World.done.ink,
            onPressed: _use,
          ),
        ),
      ]),
      children: [
        Headline(
          l.nameOfProgram(_program),
          note: [if (unknown > 0) l.keptNames(unknown), l.tapToSwap].join(' '),
        ),
        ProgramWeek(_program),
        for (final MapEntry(key: day, value: items) in _program.lists.entries)
          // A program made here has lists for days it doesn't use.
          if (_program.days.contains(day) ||
              _program.split == TrainingSplit.own) ...[
            SectionLabel(l.dayName(day)),
            for (final item in items)
              ExerciseRow(
                item.exercise,
                note: l.listed([
                  planWords(l, item, 0),
                  if (!exercises.containsKey(item.exercise)) l.notInDibs,
                ]),
                onTap: () => _swap(day, item),
              ),
          ],
      ],
    );
  }
}
