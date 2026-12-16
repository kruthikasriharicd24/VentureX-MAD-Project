import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Browser builds use SQLite compiled to WebAssembly so the local evaluator
/// cache and synthetic benchmark work without the native sqflite plugin.
void configureDatabaseFactory() {
  databaseFactory = databaseFactoryFfiWeb;
}
