import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/estreno.dart';
import 'cartelera_service.dart';
import 'notificaciones_service.dart';
import 'sesion_service.dart';

/// Estrenos favoritos ("Avísame").
///
/// - Se guardan en Supabase (tabla `favoritos`, ligados a la cuenta).
/// - Una copia de los ids se guarda en el celular para que la tarea de
///   segundo plano pueda revisar las fechas sin iniciar sesión. La copia
///   guarda también de qué cuenta es, y se borra al cerrar sesión.
/// - Cada favorito tiene su aviso programado un día antes del estreno.
class FavoritosService extends ChangeNotifier {
  FavoritosService._();
  static final instancia = FavoritosService._();

  static const claveLocal = 'favoritos_estrenos';

  /// Id de la cuenta dueña de la copia local.
  static const claveDueno = 'favoritos_estrenos_usuario';

  SupabaseClient get _db => Supabase.instance.client;
  late final _cartelera = CarteleraService();

  final Set<int> _ids = {};
  Set<int> get ids => Set.unmodifiable(_ids);
  bool esFavorito(int estrenoId) => _ids.contains(estrenoId);

  /// Lee los favoritos del servidor y vuelve a programar sus avisos
  /// (por si Cinemex cambió alguna fecha de estreno).
  Future<void> cargar() async {
    final usuario = SesionService.usuarioId;
    if (!SesionService.haySesion || usuario == null) return;
    try {
      final filas = await _db.from('favoritos').select('estreno_id');
      _ids
        ..clear()
        ..addAll(filas.map((f) => f['estreno_id'] as int));
      notifyListeners();
      await _guardarLocal();
      await reprogramarAvisos();
    } catch (_) {
      // Sin internet: se usa la copia local, solo si es de esta cuenta
      final prefs = await SharedPreferences.getInstance();
      final deEstaCuenta = prefs.getString(claveDueno) == usuario;
      _ids
        ..clear()
        ..addAll(
          deEstaCuenta
              ? (prefs.getStringList(claveLocal) ?? []).map(int.parse)
              : const <int>[],
        );
      notifyListeners();
    }
  }

  /// Olvida los favoritos de la cuenta que cerró sesión: en memoria y la
  /// copia del celular (así la tarea diaria ya no programa sus avisos).
  Future<void> limpiar() async {
    _ids.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(claveLocal);
    await prefs.remove(claveDueno);
  }

  Future<void> reprogramarAvisos() async {
    if (!NotificacionesService.disponible || _ids.isEmpty) return;
    final estrenos = await _cartelera.estrenosPorIds(_ids);
    for (final e in estrenos) {
      await NotificacionesService.programarEstreno(e);
    }
  }

  /// Marca o desmarca un estreno. Regresa un mensaje para mostrar al usuario.
  Future<String> alternar(Estreno e) async {
    SesionService.exigirSesion();
    if (_ids.contains(e.id)) {
      await _db.from('favoritos').delete().eq('estreno_id', e.id);
      _ids.remove(e.id);
      notifyListeners();
      await _guardarLocal();
      await NotificacionesService.cancelarEstreno(e.id);
      return 'Ya no te avisaremos de ${e.titulo}';
    }

    await _db.from('favoritos').insert({'estreno_id': e.id});
    _ids.add(e.id);
    notifyListeners();
    await _guardarLocal();

    if (!NotificacionesService.disponible) {
      return 'Guardado. Las notificaciones solo llegan en la app de Android.';
    }
    final permitido = await NotificacionesService.pedirPermisos();
    if (!permitido) {
      return 'Guardado, pero sin permiso de notificaciones no podremos avisarte.';
    }
    await NotificacionesService.programarEstreno(e);
    return 'Te avisaremos un día antes del estreno 🔔';
  }

  Future<void> _guardarLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(claveLocal, _ids.map((i) => '$i').toList());
    final usuario = SesionService.usuarioId;
    if (usuario != null) await prefs.setString(claveDueno, usuario);
  }
}
