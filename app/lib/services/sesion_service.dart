import 'package:supabase_flutter/supabase_flutter.dart';

import 'favoritos_service.dart';
import 'notificaciones_service.dart';

/// Error de acceso con un mensaje listo para mostrar al usuario.
class SesionException implements Exception {
  SesionException(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

/// Sesión del usuario: cuenta con correo y contraseña (Supabase Auth).
///
/// Ya no se crean sesiones anónimas. `supabase_flutter` guarda la sesión
/// en el celular, así que quien ya entró no vuelve a escribir sus datos
/// hasta que cierre sesión. Las reglas de seguridad (RLS) usan el id del
/// usuario para que cada quien vea solo sus compras y favoritos.
class SesionService {
  static GoTrueClient get _auth => Supabase.instance.client.auth;

  /// Id del usuario actual, o null si no hay sesión.
  static String? get usuarioId => _auth.currentUser?.id;

  /// Correo de la cuenta actual.
  static String? get correo => _auth.currentUser?.email;

  /// Hay una sesión de una cuenta con correo (las anónimas no cuentan).
  static bool get haySesion {
    final usuario = _auth.currentUser;
    return _auth.currentSession != null &&
        usuario != null &&
        !usuario.isAnonymous;
  }

  /// Lanza un error si no hay sesión. Las pantallas que lo llaman solo se
  /// ven con sesión, así que en la práctica no debería pasar.
  static void exigirSesion() {
    if (!haySesion) throw SesionException('Inicia sesión para continuar.');
  }

  /// Crea la cuenta. Con la confirmación de correo desactivada en
  /// Supabase, el registro deja la sesión abierta y la app entra sola.
  static Future<void> crearCuenta(String correo, String contrasena) async {
    final AuthResponse res;
    try {
      res = await _auth.signUp(email: correo, password: contrasena);
    } catch (e) {
      throw SesionException(mensajeError(e, creandoCuenta: true));
    }
    if (res.session == null) {
      // La confirmación de correo sigue activa en el proyecto de Supabase.
      throw SesionException(
        'Cuenta creada. Revisa tu correo para confirmarla y luego entra.',
      );
    }
  }

  static Future<void> entrar(String correo, String contrasena) async {
    try {
      await _auth.signInWithPassword(email: correo, password: contrasena);
    } catch (e) {
      throw SesionException(mensajeError(e));
    }
  }

  /// Cierra la sesión. Primero se borra lo que el celular guarda de la
  /// cuenta (avisos programados y copia de favoritos), luego la sesión.
  static Future<void> cerrarSesion() async {
    await limpiarDatosLocales();
    try {
      await _auth.signOut();
    } catch (_) {
      // Sin internet: la sesión local ya se borró; el servidor la olvida solo.
    }
  }

  /// Avisos y favoritos guardados en el celular. Se llama al cerrar sesión
  /// y también cuando la sesión termina sola (token vencido).
  static Future<void> limpiarDatosLocales() async {
    try {
      await NotificacionesService.cancelarTodo();
    } catch (_) {}
    await FavoritosService.instancia.limpiar();
  }

  /// Traduce los errores de Supabase a mensajes en español.
  static String mensajeError(Object e, {bool creandoCuenta = false}) {
    if (e is AuthRetryableFetchException || _esErrorDeRed(e)) {
      return _sinConexion;
    }
    if (e is AuthException) {
      final status = e.statusCode;
      switch (e.code) {
        case 'invalid_credentials':
          return 'Correo o contraseña incorrectos.';
        case 'user_already_exists':
        case 'email_exists':
          return 'Ya existe una cuenta con ese correo. Entra con tu contraseña.';
        case 'weak_password':
          return 'La contraseña es muy débil. Usa al menos 6 caracteres.';
        case 'email_not_confirmed':
          return 'Tu correo no está confirmado.';
        case 'over_request_rate_limit':
        case 'over_email_send_rate_limit':
          return 'Demasiados intentos. Espera unos minutos.';
        case 'signup_disabled':
          return 'El registro de cuentas está desactivado.';
      }
      if (status == '429') return 'Demasiados intentos. Espera unos minutos.';
    }
    return creandoCuenta
        ? 'No se pudo crear la cuenta. Inténtalo de nuevo.'
        : 'No se pudo iniciar sesión. Inténtalo de nuevo.';
  }

  /// Errores de red sin tipo propio (SocketException en Android,
  /// ClientException en web); se reconocen por el texto.
  static bool _esErrorDeRed(Object e) {
    final t = e.toString();
    return t.contains('SocketException') ||
        t.contains('ClientException') ||
        t.contains('Failed host lookup') ||
        t.contains('XMLHttpRequest');
  }

  static const _sinConexion =
      'Sin conexión a internet. Revisa tu red e inténtalo de nuevo.';
}
