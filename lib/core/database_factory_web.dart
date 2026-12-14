import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Browser builds use SQLite compiled to WebAssembly so the same local demo
/// workspace works without the native sqflite plugin.
void configureDatabaseFactory() {
  databaseFactory = databaseFactoryFfiWeb;
}
