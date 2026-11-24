import 'dart:async';

import 'package:flutter/foundation.dart';

/// Marker for an immutable, value-based screen state.
///
/// MVI states are deliberately data-only: controllers copy them with
/// `copyWith`, and widgets rebuild from the single snapshot they receive.
abstract class UiState {
  const UiState();
}

/// Marker for an immutable user intention (tap, text change, swipe, ...).
abstract class UiEvent {
  const UiEvent();
}

/// Marker for a one-off side effect (snackbar, navigation, haptic, share).
abstract class UiEffect {
  const UiEffect();
}

/// A small, dependency-free MVI controller.
///
/// Existing `ChangeNotifier` view models remain supported, so screens can be
/// migrated incrementally. New screens use [state], [dispatch] and [effects]
/// instead of mutable field soup.
abstract class MviController<S extends UiState, E extends UiEvent,
    F extends UiEffect> extends ChangeNotifier {
  MviController(this.state);

  S state;

  final StreamController<F> _effectController =
      StreamController<F>.broadcast();

  Stream<F> get effects => _effectController.stream;

  /// Replaces the state and notifies listeners only when it actually changes.
  void setState(S next) {
    if (next == state) return;
    state = next;
    notifyListeners();
  }

  void dispatch(E event);

  void emitEffect(F effect) {
    if (!_effectController.isClosed) _effectController.add(effect);
  }

  @override
  void dispose() {
    _effectController.close();
    super.dispose();
  }
}
