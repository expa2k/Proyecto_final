import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/recordatorios.dart';
import '../services/sesion_service.dart';
import 'inicio_screen.dart';
import 'login_screen.dart';

/// Decide qué ver al abrir la app: con sesión guardada, la cartelera;
/// sin sesión, la pantalla de acceso. Escucha los cambios de sesión para
/// cambiar sola al entrar o al cerrar sesión.
///
/// Los parámetros existen para las pruebas; en la app se usan los de Supabase.
class PuertaSesion extends StatefulWidget {
  const PuertaSesion({
    super.key,
    this.cambios,
    this.haySesion,
    this.alEntrar,
    this.alSalir,
    this.inicio,
    this.login,
  });

  final Stream<AuthState>? cambios;
  final bool Function()? haySesion;
  final Future<void> Function()? alEntrar;
  final Future<void> Function()? alSalir;
  final Widget? inicio;
  final Widget? login;

  @override
  State<PuertaSesion> createState() => _PuertaSesionState();
}

class _PuertaSesionState extends State<PuertaSesion> {
  StreamSubscription<AuthState>? _sub;
  late bool _conSesion;

  bool _leerSesion() => (widget.haySesion ?? () => SesionService.haySesion)();

  @override
  void initState() {
    super.initState();
    _conSesion = _leerSesion();
    _quitarSesionAnonima();
    if (_conSesion) _alEntrar();
    final cambios =
        widget.cambios ?? Supabase.instance.client.auth.onAuthStateChange;
    _sub = cambios.listen(_alCambiar, onError: (_) {});
  }

  /// Un celular con sesión anónima de la versión anterior debe ver el login.
  void _quitarSesionAnonima() {
    if (widget.haySesion != null) return;
    final usuario = Supabase.instance.client.auth.currentUser;
    if (usuario != null && usuario.isAnonymous) {
      // También se borran los avisos y favoritos que dejó esa sesión.
      unawaited(
        SesionService.limpiarDatosLocales()
            .then((_) => Supabase.instance.client.auth.signOut())
            .catchError((_) {}),
      );
    }
  }

  void _alCambiar(AuthState estado) {
    final ahora = _leerSesion();
    if (ahora == _conSesion) return;
    if (!mounted) return;
    if (!ahora) {
      // Quita las pantallas abiertas encima (película, compra…) para que
      // "atrás" no regrese a la cartelera.
      Navigator.of(context).popUntil((ruta) => ruta.isFirst);
    }
    setState(() => _conSesion = ahora);
    if (ahora) {
      _alEntrar();
    } else {
      // También cubre la sesión que termina sola (token vencido).
      unawaited(
        (widget.alSalir ?? SesionService.limpiarDatosLocales)().catchError(
          (_) {},
        ),
      );
    }
  }

  /// Carga los favoritos de la cuenta y vuelve a programar sus avisos.
  void _alEntrar() {
    unawaited(
      (widget.alEntrar ?? sincronizarRecordatorios)().catchError((_) {}),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _conSesion
        ? (widget.inicio ?? const InicioScreen())
        : (widget.login ?? const LoginScreen());
  }
}
