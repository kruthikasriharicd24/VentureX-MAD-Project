import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/data/cloud_models.dart';

/// Owns the Supabase client lifecycle. Initialization is deliberately lazy and
/// failure-tolerant so the app can render a clear setup/connection error, but
/// no cloud action is ever attempted against a missing client.
class SupabaseService {
  SupabaseService();

  /// Must match the redirect URL configured in Supabase Auth > URL
  /// Configuration and the intent filter in AndroidManifest.xml. Web builds
  /// reuse the current origin because custom schemes do not open in a browser.
  static String get authRedirect =>
      kIsWeb ? Uri.base.origin : 'com.venturex.app://auth-callback';

  SupabaseClient? _client;
  String? _error;
  bool _recoveryPending = false;
  StreamSubscription<Uri>? _linkSubscription;
  StreamSubscription<AuthState>? _authSubscription;

  bool get isReady => _client != null;
  String? get error => _error;
  SupabaseClient? get client => _client;

  /// True when a recovery link signed this device in and the new password has
  /// not been saved yet. Set from both the raw deep link and the auth event so
  /// a cold start cannot lose the recovery screen.
  bool get recoveryPending => _recoveryPending;

  Future<void> initialize() async {
    if (!VxConfig.isCloudConfigured) {
      _error = VxConfig.configErrorMessage;
      return;
    }
    try {
      // Supabase consumes the launch link while initializing. Watching first
      // records `type=recovery` even if its auth event fires before any UI is
      // listening.
      await _watchRecoveryLinks();
      await Supabase.initialize(
        // Validation already accepted the project URL; trimming a trailing
        // slash keeps client endpoint joins canonical.
        url: VxConfig.supabaseUrl.trim().replaceFirst(RegExp(r'/+$'), ''),
        publishableKey: VxConfig.supabaseAnonKey.trim(),
      );
      _client = Supabase.instance.client;
      _authSubscription = _client!.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.passwordRecovery) {
          _recoveryPending = true;
        }
      });
      _error = null;
    } catch (e) {
      _client = null;
      _error = 'Supabase could not be initialized: $e';
    }
  }

  Future<void> _watchRecoveryLinks() async {
    if (kIsWeb) return;
    try {
      final links = AppLinks();
      final initial = await links.getInitialLink();
      if (_isRecoveryLink(initial)) _recoveryPending = true;
      _linkSubscription = links.uriLinkStream.listen((uri) {
        if (_isRecoveryLink(uri)) _recoveryPending = true;
      });
    } catch (_) {
      // Deep links are an enhancement; password recovery still works while the
      // app is already open through Supabase's own observer.
    }
  }

  bool _isRecoveryLink(Uri? uri) {
    if (uri == null) return false;
    final fragment = Uri.splitQueryString(uri.fragment);
    return uri.queryParameters['type'] == 'recovery' ||
        fragment['type'] == 'recovery';
  }

  void clearRecovery() => _recoveryPending = false;

  /// Releases deep-link and auth listeners. The app keeps the service for its
  /// whole lifetime; this exists for tests and for a clean hot restart.
  Future<void> dispose() async {
    await _linkSubscription?.cancel();
    await _authSubscription?.cancel();
    _linkSubscription = null;
    _authSubscription = null;
  }

  Future<void> signOut() async {
    if (isReady) {
      try {
        await _client!.auth.signOut();
      } catch (_) {
        // Local sign-out still proceeds.
      }
    }
    _recoveryPending = false;
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String displayName,
    required String role,
    required String country,
    required String stateRegion,
    required String city,
    required String phone,
  }) async {
    final client = _client;
    if (client == null) throw StateError('Supabase is not configured');
    return client.auth.signUp(
      email: email,
      password: password,
      data: {
        'display_name': displayName,
        'role': role,
        'country': country,
        'state_region': stateRegion,
        'city': city,
        'phone': phone,
      },
      emailRedirectTo: authRedirect,
    );
  }

  /// Sends a Supabase recovery email. The link opens
  /// `com.venturex.app://auth-callback`, which `onAuthStateChange` reports as a
  /// `passwordRecovery` event.
  Future<void> requestPasswordReset(String email) async {
    final client = _client;
    if (client == null) throw StateError('Supabase is not configured');
    await client.auth.resetPasswordForEmail(email, redirectTo: authRedirect);
  }

  /// Applies the new password for the recovery session opened by the email.
  Future<void> updatePassword(String password) async {
    final client = _client;
    if (client == null) throw StateError('Supabase is not configured');
    await client.auth.updateUser(UserAttributes(password: password));
    _recoveryPending = false;
  }

  /// Reads the signed-in user's public profile row.
  Future<CloudProfile?> fetchProfile(String userId) async {
    final client = _client;
    if (client == null) return null;
    final row = await client
        .from('profiles')
        .select(
            'id, display_name, avatar_url, bio, role, country, state_region, city, phone, created_at, updated_at')
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return CloudProfile(
      id: row['id'] as String? ?? userId,
      displayName: (row['display_name'] as String? ?? '').trim(),
      avatarUrl: row['avatar_url'] as String?,
      bio: row['bio'] as String? ?? '',
      role: ((row['role'] as String?) ?? 'entrepreneur').toLowerCase(),
      country: (row['country'] as String?) ?? '',
      stateRegion: (row['state_region'] as String?) ?? '',
      city: (row['city'] as String?) ?? '',
      phone: (row['phone'] as String?) ?? '',
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(row['updated_at']?.toString() ?? ''),
    );
  }

  /// Upserts the profile row (the source of truth for the community), then
  /// mirrors allowed fields into auth metadata. Role is not changed here.
  Future<void> updateProfile({
    required String userId,
    required String displayName,
    String? bio,
    String? country,
    String? stateRegion,
    String? city,
    String? phone,
  }) async {
    final client = _client;
    if (client == null) throw StateError('Supabase is not configured');
    await client.from('profiles').upsert(
      {
        'id': userId,
        'display_name': displayName,
        if (bio != null) 'bio': bio,
        if (country != null) 'country': country,
        if (stateRegion != null) 'state_region': stateRegion,
        if (city != null) 'city': city,
        if (phone != null) 'phone': phone,
      },
      onConflict: 'id',
    );
    await client.auth.updateUser(
      UserAttributes(data: {
        'display_name': displayName,
        if (country != null) 'country': country,
        if (stateRegion != null) 'state_region': stateRegion,
        if (city != null) 'city': city,
        if (phone != null) 'phone': phone,
      }),
    );
  }
}
