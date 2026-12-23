import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart';

import '../domain/strokes.dart';

class WorksheetWord {
  const WorksheetWord({
    required this.readings,
    required this.gloss,
    required this.characters,
  });

  final List<String> readings;
  final String gloss;
  final List<CharacterStrokes> characters;
}

class Worksheet {
  const Worksheet({
    required this.title,
    required this.words,
    required this.rowsPerWord,
    required this.textFont,
  });

  static const List<int> rowOptions = [1, 2, 3, 4, 5];
  static const int cellsPerRow = 14;
  static const double _cell = 34;
  static const double _strokeStep = 19;
  static const PdfColor _frame = PdfColor.fromInt(0xFF9AA0AD);
  static const PdfColor _guide = PdfColor.fromInt(0xFFD5D8DF);
  static const PdfColor _ink = PdfColor.fromInt(0xFF111111);
  static const PdfColor _newStroke = PdfColor.fromInt(0xFFD7232C);

  final String title;
  final List<WorksheetWord> words;
  final int rowsPerWord;
  final ByteData textFont;

  Future<Uint8List> build() {
    final font = Font.ttf(textFont);
    final document = Document(
      title: title,
      theme: ThemeData.withFont(base: font, bold: font),
    );
    document.addPage(
      MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const EdgeInsets.symmetric(horizontal: 50, vertical: 40),
        maxPages: words.length + 1,
        header: (context) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(title, style: const TextStyle(fontSize: 15)),
          );
        },
        build: (context) {
          return [for (final word in words) _wordBlock(word)];
        },
      ),
    );
    return document.save();
  }

  Widget _wordBlock(WorksheetWord word) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: _frame, width: 0.8),
        borderRadius: const BorderRadius.all(Radius.circular(10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final reading in word.readings)
                SizedBox(
                  width: _cell,
                  child: Text(
                    reading,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 9),
                  ),
                ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  word.gloss,
                  maxLines: 1,
                  style: const TextStyle(fontSize: 9, color: _frame),
                ),
              ),
            ],
          ),
          SizedBox(height: 3),
          for (var row = 0; row < rowsPerWord; row += 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: _gridRow(row == 0 ? word.characters : const []),
            ),
          for (final character in word.characters) _strokeOrder(character),
        ],
      ),
    );
  }

  Widget _gridRow(List<CharacterStrokes> characters) {
    return Row(
      children: [
        for (var column = 0; column < cellsPerRow; column += 1)
          CustomPaint(
            size: const PdfPoint(_cell, _cell),
            painter: (canvas, size) {
              _drawCell(canvas, size.x);
              if (column < characters.length) {
                final character = characters[column];
                for (var index = 0; index < character.length; index += 1) {
                  _drawStroke(canvas, character, index, size.x, _ink);
                }
              }
            },
          ),
      ],
    );
  }

  Widget _strokeOrder(CharacterStrokes character) {
    return Wrap(
      children: [
        for (var step = 0; step < character.length; step += 1)
          CustomPaint(
            size: const PdfPoint(_strokeStep, _strokeStep),
            painter: (canvas, size) {
              for (var index = 0; index <= step; index += 1) {
                _drawStroke(
                  canvas,
                  character,
                  index,
                  size.x,
                  index == step ? _newStroke : _ink,
                );
              }
            },
          ),
      ],
    );
  }

  static void _drawCell(PdfGraphics canvas, double size) {
    canvas
      ..setStrokeColor(_guide)
      ..setLineWidth(0.4)
      ..drawLine(0, 0, size, size)
      ..drawLine(0, size, size, 0)
      ..drawLine(size / 2, 0, size / 2, size)
      ..drawLine(0, size / 2, size, size / 2)
      ..strokePath()
      ..setStrokeColor(_frame)
      ..setLineWidth(0.7)
      ..drawRect(0, 0, size, size)
      ..strokePath();
  }

  static void _drawStroke(
    PdfGraphics canvas,
    CharacterStrokes character,
    int index,
    double size,
    PdfColor color,
  ) {
    const bottom = CharacterStrokes.boxSize - CharacterStrokes.topLine;
    const margin = 0.06;
    final scale = size * (1 - 2 * margin) / CharacterStrokes.boxSize;
    double x(StrokePoint point) {
      return size * margin + point.x * scale;
    }

    double y(StrokePoint point) {
      return size * margin + (point.y + bottom) * scale;
    }

    canvas.setFillColor(color);
    for (final step in OutlineStep.parse(character.outlines[index])) {
      final points = step.points;
      switch (step.kind) {
        case OutlineStepKind.move:
          canvas.moveTo(x(points[0]), y(points[0]));
        case OutlineStepKind.line:
          canvas.lineTo(x(points[0]), y(points[0]));
        case OutlineStepKind.curve:
          canvas.curveTo(
            x(points[0]),
            y(points[0]),
            x(points[1]),
            y(points[1]),
            x(points[2]),
            y(points[2]),
          );
        case OutlineStepKind.close:
          canvas.closePath();
      }
    }
    canvas.fillPath();
  }
}
