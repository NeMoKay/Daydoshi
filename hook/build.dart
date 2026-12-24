import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:crypto/crypto.dart';
import 'package:hooks/hooks.dart';

const String libraryName = 'onnxruntime';
const String libraryVersion = '1.28.2';
const String archiveName = 'onnxruntime-osx-arm64-$libraryVersion';
const String archiveHash =
    'c4fceacfc53765d0869dc9180c31ec91054d149017a99d1e80ffe28dc79596de';
const String archiveAddress =
    'https://github.com/microsoft/onnxruntime/releases/download/'
    'v$libraryVersion/$archiveName.tgz';

Future<void> main(List<String> arguments) async {
  await build(arguments, (input, output) async {
    if (!input.config.buildCodeAssets) {
      return;
    }
    final target = input.config.code;
    if (target.targetOS == OS.windows) {
      output.assets.code.add(
        CodeAsset(
          package: input.packageName,
          name: libraryName,
          linkMode: DynamicLoadingSystem(Uri(path: '$libraryName.dll')),
        ),
      );
    }
    if (target.targetOS == OS.macOS &&
        target.targetArchitecture == Architecture.arm64) {
      output.assets.code.add(
        CodeAsset(
          package: input.packageName,
          name: libraryName,
          linkMode: DynamicLoadingBundled(),
          file: await prepareLibrary(input.outputDirectoryShared),
        ),
      );
    }
  });
}

Future<Uri> prepareLibrary(Uri folder) async {
  final library = File.fromUri(folder.resolve('lib$libraryName.dylib'));
  if (library.existsSync()) {
    return library.uri;
  }
  final archive = File.fromUri(folder.resolve('$archiveName.tgz'));
  await download(Uri.parse(archiveAddress), archive);
  final hash = sha256.convert(await archive.readAsBytes());
  if ('$hash' != archiveHash) {
    throw StateError('Скачался другой файл $archiveName: $hash');
  }
  final unpacked = await Process.run('tar', [
    'xzf',
    archive.path,
    '-C',
    Directory.fromUri(folder).path,
    '$archiveName/lib/lib$libraryName.$libraryVersion.dylib',
  ]);
  if (unpacked.exitCode != 0) {
    throw StateError('Не распаковался $archiveName: ${unpacked.stderr}');
  }
  final source = folder.resolve(
    '$archiveName/lib/lib$libraryName.$libraryVersion.dylib',
  );
  await File.fromUri(source).rename(library.path);
  await archive.delete();
  return library.uri;
}

Future<void> download(Uri address, File target) async {
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(address)).close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Ответ ${response.statusCode}', uri: address);
    }
    await response.pipe(target.openWrite());
  } finally {
    client.close();
  }
}
