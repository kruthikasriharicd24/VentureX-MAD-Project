// Platform-aware sqflite factory selection.
//
// Mobile uses the native sqflite plugin. Web uses the SQLite/WASM factory so
// the local evaluator cache and synthetic benchmark work in a browser build.
export 'database_factory_io.dart'
    if (dart.library.html) 'database_factory_web.dart';
