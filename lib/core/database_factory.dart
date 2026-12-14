// Platform-aware sqflite factory selection.
//
// Mobile uses the native sqflite plugin. Web uses the SQLite/WASM factory so
// the existing local demo workspace can run in a browser for live demos.
export 'database_factory_io.dart' if (dart.library.html) 'database_factory_web.dart';
