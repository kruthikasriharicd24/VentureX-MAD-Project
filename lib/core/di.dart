import 'package:get_it/get_it.dart';

import 'package:venturex/core/biometric_service.dart';
import 'package:venturex/core/secure_session.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/data/database.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/state/directory_state.dart';
import 'package:venturex/state/evaluation_state.dart';
import 'package:venturex/state/review_state.dart';

/// Service locator — the Flutter counterpart of Hilt.
///
/// Dependencies are registered once during bootstrap. Widgets still receive
/// their view models through `provider`, but all non-widget collaborators are
/// resolved here, keeping constructors short and testable.
final GetIt getIt = GetIt.instance;

void configureDependencies({
  required AppDatabase database,
  required AppRepository repository,
  required SettingsStore settings,
  required SecureSession session,
  required BiometricService biometrics,
}) {
  if (getIt.isRegistered<AppRepository>()) getIt.reset();

  getIt.registerSingleton<AppDatabase>(database);
  getIt.registerSingleton<AppRepository>(repository);
  getIt.registerSingleton<SettingsStore>(settings);
  getIt.registerSingleton<SecureSession>(session);
  getIt.registerSingleton<BiometricService>(biometrics);

  getIt.registerFactory<DirectoryState>(() => DirectoryState());
  getIt.registerFactory<EvaluationState>(() => EvaluationState());
  getIt.registerFactory<ReviewState>(() => ReviewState());
}
