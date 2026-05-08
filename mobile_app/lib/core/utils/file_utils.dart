/// Conditional import: uses dart:io on native, stub on web.
library;

export 'file_utils_stub.dart' if (dart.library.io) 'file_utils_native.dart';
