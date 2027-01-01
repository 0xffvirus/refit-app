import 'dart:math';
import 'package:flutter/material.dart';

/// Words [from] to [to] on a coloured patch. Without a [fill] they only change
/// their colour.
typedef Mark = ({int from, int to, Color? fill, Color ink, bool struck});

/// Text with some of its words on coloured patches. They are painted behind
/// the text, because widgets inside a text change places in Arabic when there
/// are two on one line.
class MarkedText extends StatefulWidget {
  final String text;

  /// In the order of the text, and not over each other.
  final List<Mark> marks;
  final TextStyle style;

  const MarkedText(
    this.text, {
    super.key,
    required this.marks,
    required this.style,
  });

  @override
  State<MarkedText> createState() => MarkedTextState();
}

class MarkedTextState extends State<MarkedText> {
  final _painter = TextPainter();

  /// Where each mark is in the text with its padding.
  List<TextRange> _ranges = const [];

  @override
  void dispose() {
    _painter.dispose();
    super.dispose();
  }

  void _lay(double width, TextScaler scaler) {
    final text = widget.text;
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    // A space that never breaks is the padding of a patch.
    final pad = TextSpan(
      text: '\u00a0',
      style: TextStyle(fontSize: (style.fontSize ?? 20) * 0.85),
    );
    final spans = <InlineSpan>[], ranges = <TextRange>[];
    var at = 0, added = 0;
    for (final mark in widget.marks) {
      spans
        ..add(TextSpan(text: text.substring(at, mark.from)))
        ..add(pad)
        ..add(
          TextSpan(
            text: text.substring(mark.from, mark.to),
            style: TextStyle(
              color: mark.ink,
              fontWeight: FontWeight.w800,
              decoration: mark.struck ? TextDecoration.lineThrough : null,
            ),
          ),
        )
        ..add(pad);
      ranges.add(TextRange(start: mark.from + added, end: mark.to + added + 2));
      added += 2;
      at = mark.to;
    }
    spans.add(TextSpan(text: text.substring(at)));
    _ranges = ranges;
    _painter
      ..text = TextSpan(style: style, children: spans)
      ..textScaler = scaler
      ..textDirection = RegExp('[\u0590-\u08ff]').hasMatch(text)
          ? TextDirection.rtl
          : TextDirection.ltr
      ..layout(minWidth: width, maxWidth: width);
  }

  /// One patch for each line that mark [i] is on.
  List<Rect> patches(int i) {
    final lines = <Rect>[];
    for (final box in _painter.getBoxesForSelection(
      TextSelection(baseOffset: _ranges[i].start, extentOffset: _ranges[i].end),
    )) {
      final rect = box.toRect();
      if (lines.isNotEmpty &&
          lines.last.overlaps(rect.inflate(1)) &&
          (lines.last.center.dy - rect.center.dy).abs() < rect.height / 2) {
        lines.last = lines.last.expandToInclude(rect);
      } else if (rect.width > 0) {
        lines.add(rect);
      }
    }
    // A little lower than a line, so that patches under each other stay apart.
    final style = _painter.text!.style!;
    final size = style.fontSize ?? 20;
    final height = size * min(style.height ?? 1.2, 1.3) - 3;
    return [
      for (final line in lines)
        Rect.fromCenter(
          center: line.center,
          width: line.width + size * 0.06,
          height: _painter.textScaler.scale(height),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return Semantics(
      label: widget.text,
      child: LayoutBuilder(
        builder: (context, box) {
          _lay(box.maxWidth, scaler);
          return CustomPaint(
            size: Size(box.maxWidth, _painter.height),
            painter: _Patches(this, widget.marks),
          );
        },
      ),
    );
  }
}

class _Patches extends CustomPainter {
  final MarkedTextState state;
  final List<Mark> marks;

  const _Patches(this.state, this.marks);

  @override
  void paint(Canvas canvas, Size size) {
    for (final (i, mark) in marks.indexed) {
      if (mark.fill == null) continue;
      for (final patch in state.patches(i)) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(patch, Radius.circular(patch.height * 0.24)),
          Paint()..color = mark.fill!,
        );
      }
    }
    state._painter.paint(canvas, Offset.zero);
  }

  // Made again only when the words or their marks change.
  @override
  bool shouldRepaint(_Patches old) => true;
}
