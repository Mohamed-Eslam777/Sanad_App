import 'package:path_provider/path_provider.dart';

/// Returns the system temp directory path on native platforms.
Future<String> getTempDirPath() async {
  final dir = await getTemporaryDirectory();
  return dir.path;
}