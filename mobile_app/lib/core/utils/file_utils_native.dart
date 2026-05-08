import 'dart:io';

/// Returns file size in bytes on native platforms.
Future<int> getFileSize(String path) async {
  final file = File(path);
  if (!file.existsSync()) return 0;
  return file.lengthSync();
}

/// Deletes a file on native platforms.
Future<void> deleteFile(String path) async {
  try {
    File(path).deleteSync();
  } catch (_) {}
}