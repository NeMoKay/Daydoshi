enum PartRole { none, meaning, sound }

enum SoundLikeness { distant, close, same }

class SignPart {
  const SignPart({
    required this.sign,
    required this.name,
    this.role = PartRole.none,
  });

  final String sign;
  final String name;
  final PartRole role;
}

class SignBreakdown {
  const SignBreakdown({
    required this.sign,
    required this.parts,
    this.strokeParts = const [],
    this.soundReading = '',
    this.likeness = SoundLikeness.distant,
    this.note = '',
  });

  final String sign;
  final List<SignPart> parts;
  final List<int?> strokeParts;
  final String soundReading;
  final SoundLikeness likeness;
  final String note;

  bool get hasParts {
    return parts.isNotEmpty;
  }

  int? partOfStroke(int stroke) {
    if (stroke >= strokeParts.length) {
      return null;
    }
    return strokeParts[stroke];
  }

  String get soundHint {
    final part = _partWith(PartRole.sound);
    if (part == null) {
      return '';
    }
    final source = '${part.sign} $soundReading';
    switch (likeness) {
      case SoundLikeness.same:
        return 'Чтение подсказывает $source';
      case SoundLikeness.close:
        return 'Читается похоже на $source';
      case SoundLikeness.distant:
        return 'Звуковая часть $source, но сейчас читается иначе';
    }
  }

  SignPart? _partWith(PartRole role) {
    for (final part in parts) {
      if (part.role == role) {
        return part;
      }
    }
    return null;
  }

  static List<int?> parseStrokes(String text) {
    return [for (final mark in text.split('')) int.tryParse(mark)];
  }
}
