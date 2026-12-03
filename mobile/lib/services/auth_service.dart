import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/errors.dart';

class AuthService {
  SupabaseClient get _client => Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;
  String? get currentUserId => currentUser?.id;

  Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;

  /// Inicia sesión y valida que el usuario tenga rol Técnico.
  Future<void> signIn(String email, String password) async {
    final res = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = res.user;
    if (user == null) {
      throw const AppException('No se pudo iniciar sesión.');
    }

    try {
      final profile = await _client
          .from('profiles')
          .select('rol')
          .eq('id', user.id)
          .maybeSingle();
      final rol = profile?['rol'] as String?;
      if (rol != null && rol != 'Tecnico') {
        await _client.auth.signOut();
        throw const AppException(
          'Esta app es solo para técnicos. Usa el panel web si eres coordinador.',
        );
      }
    } on PostgrestException {
      // Si el perfil no se puede leer, RLS seguirá limitando los datos
      // de órdenes al técnico autenticado.
    }
  }

  Future<String?> nombreUsuario() async {
    final uid = currentUserId;
    if (uid == null) return null;
    try {
      final profile = await _client
          .from('profiles')
          .select('nombre')
          .eq('id', uid)
          .maybeSingle();
      return profile?['nombre'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut() => _client.auth.signOut();
}
