import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Stores each teacher's card logo in the app's private local storage.
class TeacherLogoStorage {
  static Future<File> _fileFor(String teacherId) async {
    final directory = await getApplicationSupportDirectory();
    return File('${directory.path}/teacher_logo_$teacherId.jpg');
  }

  static Future<void> save(String teacherId, Uint8List bytes) async {
    final file = await _fileFor(teacherId);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
  }

  static Future<Uint8List?> readBytes(String teacherId) async {
    final file = await _fileFor(teacherId);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  static Future<String?> readDataUri(String teacherId) async {
    final bytes = await readBytes(teacherId);
    return bytes == null ? null : 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }
}
