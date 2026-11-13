import 'package:supabase_flutter/supabase_flutter.dart';

/// Sesión del usuario.
///
/// No pedimos correo ni contraseña: cada celular obtiene una sesión
/// anónima de Supabase Auth. Con ella sus compras y sus favoritos quedan
/// ligados a ese dispositivo y las reglas de seguridad (RLS) hacen que
/// nadie más los pueda ver.
class SesionService {
  static SupabaseClient get _db => Supabase.instance.client;

  /// Id del usuario actual, o null si todavía no hay sesión.
  static String? get usuarioId => _db.auth.currentUser?.id;

  /// Se asegura de que haya una sesión. Si ya había una guardada en el
  /// dispositivo la reutiliza; si no, crea una anónima.
  static Future<void> asegurar() async {
    if (_db.auth.currentSession != null) return;
    await _db.auth.signInAnonymously();
  }
}
