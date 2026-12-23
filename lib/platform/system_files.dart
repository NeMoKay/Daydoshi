import 'dart:convert';

import 'package:file_selector/file_selector.dart';

import '../app/services.dart';

class SystemFiles implements FileExchange {
  const SystemFiles();

  @override
  Future<bool> save(SavedFile file) async {
    final name = '${file.name}.${file.extension}';
    final location = await getSaveLocation(
      suggestedName: name,
      acceptedTypeGroups: [
        XTypeGroup(label: file.description, extensions: [file.extension]),
      ],
    );
    if (location == null) {
      return false;
    }
    final target = XFile.fromData(file.bytes, name: name);
    await target.saveTo(_withExtension(location.path, file.extension));
    return true;
  }

  static String _withExtension(String path, String extension) {
    if (path.isEmpty || path.toLowerCase().endsWith('.$extension')) {
      return path;
    }
    return '$path.$extension';
  }

  @override
  Future<String?> openText({
    required String description,
    required List<String> extensions,
  }) async {
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(label: description, extensions: extensions),
      ],
    );
    if (file == null) {
      return null;
    }
    return utf8.decode(await file.readAsBytes(), allowMalformed: true);
  }
}
