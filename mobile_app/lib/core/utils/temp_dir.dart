// Conditional import: uses path_provider on native, stub on web.
export 'temp_dir_stub.dart'
    if (dart.library.io) 'temp_dir_native.dart';