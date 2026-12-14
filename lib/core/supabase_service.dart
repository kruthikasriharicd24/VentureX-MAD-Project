import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:venturex/core/config.dart';

/// Owns the Supabase client lifecycle. Initialization is deliberately lazy and
/// failure-tolerant: a missing key or unreachable project must not stop the app
/// from opening its local demo workspace.
class SupabaseService {
  SupabaseService();

  SupabaseClient? _client;
  String? _error;

  bool get isReady => _client != null;
  String? get error => _error;
  SupabaseClient? get client => _client;

  Future<void> initialize() async {
    if (!VxConfig.isCloudConfigured) {
      _error = 'Supabase is not configured. Running the local demo workspace.';
      return;
    }
    try {
      await Supabase.initialize(
        url: VxConfig.supabaseUrl,
        publishableKey: VxConfig.supabaseAnonKey,
      );
      _client = Supabase.instance.client;
      _error = null;
    } catch (e) {
      _client = null;
      _error = 'Supabase could not be initialized: $e';
    }
  }

  Future<void> signOut() async {
    if (isReady) {
      try {
        await _client!.auth.signOut();
      } catch (_) {
        // Local sign-out still proceeds.
      }
    }
  }
}
