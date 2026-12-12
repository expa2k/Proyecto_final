/// Validaciones de la pantalla de acceso (antes de llamar a Supabase).
library;

/// Mínimo de Supabase (`minimum_password_length = 6`).
const largoMinimoContrasena = 6;

final _formatoCorreo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Correo tal como se manda al servidor: sin espacios y en minúsculas.
String normalizarCorreo(String correo) => correo.trim().toLowerCase();

/// Regresa el mensaje de error, o null si el correo es válido.
String? validarCorreo(String? correo) {
  final c = normalizarCorreo(correo ?? '');
  if (c.isEmpty || !_formatoCorreo.hasMatch(c)) {
    return 'Escribe un correo válido';
  }
  return null;
}

/// Al crear cuenta se exige el largo mínimo; al entrar solo que no esté
/// vacía (la regla la aplica el servidor).
String? validarContrasena(String? contrasena, {required bool creandoCuenta}) {
  final c = contrasena ?? '';
  if (c.isEmpty) return 'Escribe tu contraseña';
  if (creandoCuenta && c.length < largoMinimoContrasena) {
    return 'La contraseña debe tener al menos $largoMinimoContrasena caracteres';
  }
  return null;
}
