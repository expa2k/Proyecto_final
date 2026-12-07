import 'package:cartelera_cinemex/services/sesion_service.dart';
import 'package:cartelera_cinemex/services/validacion_acceso.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('validarCorreo', () {
    test('acepta correos válidos', () {
      expect(validarCorreo('jorge123@correo.com'), isNull);
      expect(validarCorreo('  Jorge123@Correo.com '), isNull);
    });
    test('rechaza vacíos o sin formato', () {
      for (final c in ['', 'jorge', 'jorge@', 'jorge@correo', '@correo.com']) {
        expect(validarCorreo(c), 'Escribe un correo válido', reason: c);
      }
    });
    test('normaliza espacios y mayúsculas', () {
      expect(normalizarCorreo('  Jorge123@Correo.COM '), 'jorge123@correo.com');
    });
  });

  group('validarContrasena', () {
    test('al crear cuenta exige 6 caracteres', () {
      expect(validarContrasena('12345', creandoCuenta: true), isNotNull);
      expect(validarContrasena('123456', creandoCuenta: true), isNull);
    });
    test('al entrar solo exige que no esté vacía', () {
      expect(validarContrasena('', creandoCuenta: false), isNotNull);
      expect(validarContrasena('123', creandoCuenta: false), isNull);
    });
  });

  group('mensajeError', () {
    test('credenciales incorrectas', () {
      expect(
        SesionService.mensajeError(
          const AuthApiException(
            'Invalid login credentials',
            statusCode: '400',
            code: 'invalid_credentials',
          ),
        ),
        'Correo o contraseña incorrectos.',
      );
    });
    test('correo ya registrado', () {
      expect(
        SesionService.mensajeError(
          const AuthApiException(
            'User already registered',
            statusCode: '422',
            code: 'user_already_exists',
          ),
          creandoCuenta: true,
        ),
        contains('Ya existe una cuenta'),
      );
    });
    test('sin conexión', () {
      expect(
        SesionService.mensajeError(AuthRetryableFetchException()),
        contains('Sin conexión'),
      );
    });
    test('error desconocido', () {
      expect(
        SesionService.mensajeError(Exception('x'), creandoCuenta: true),
        'No se pudo crear la cuenta. Inténtalo de nuevo.',
      );
    });
  });
}
