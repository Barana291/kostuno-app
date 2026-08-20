import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

abstract interface class KostunoFileService {
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required List<String> allowedExtensions,
  });

  Future<Uint8List?> pickBackup();

  Future<void> share({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  });
}

class SystemKostunoFileService implements KostunoFileService {
  @override
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required List<String> allowedExtensions,
  }) async {
    final uri = await FilePicker.saveFile(
      dialogTitle: 'Datei speichern',
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    return uri != null;
  }

  @override
  Future<Uint8List?> pickBackup() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Kostuno-Backup auswählen',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    return file?.readAsBytes();
  }

  @override
  Future<void> share({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final tempRoot = await getTemporaryDirectory();
    final exportDirectory = Directory(
      '${tempRoot.path}${Platform.pathSeparator}kostuno_exports',
    );
    await exportDirectory.create(recursive: true);
    final file = File(
      '${exportDirectory.path}${Platform.pathSeparator}$fileName',
    );
    await file.writeAsBytes(bytes, flush: true);
    try {
      await SharePlus.instance.share(
        ShareParams(
          title: 'Kostuno-Datei teilen',
          files: [XFile(file.path, mimeType: mimeType)],
          fileNameOverrides: [fileName],
        ),
      );
    } finally {
      if (await file.exists()) await file.delete();
    }
  }
}

String datedFileName(String prefix, String extension, {DateTime? now}) {
  final date = now ?? DateTime.now();
  final stamp =
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
  return '$prefix-$stamp.$extension';
}
