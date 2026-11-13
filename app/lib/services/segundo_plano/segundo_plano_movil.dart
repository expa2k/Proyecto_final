import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:workmanager/workmanager.dart';

import '../../config/supabase_config.dart';
import '../../models/estreno.dart';
import '../favoritos_service.dart';
import '../notificaciones_service.dart';

const _tarea = 'revisar-estrenos-favoritos';

/// Punto de entrada de la tarea en segundo plano (Android la llama aunque
/// la app esté cerrada). Lee los favoritos guardados en el celular,
/// consulta sus fechas de estreno en Supabase y reprograma los avisos.
@pragma('vm:entry-point')
void despachadorSegundoPlano() {
  Workmanager().executeTask((tarea, datos) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = (prefs.getStringList(FavoritosService.claveLocal) ?? [])
          .map(int.parse)
          .toList();
      if (ids.isEmpty) return true;

      // Los estrenos son de lectura pública: no hace falta iniciar sesión.
      final db = SupabaseClient(
        SupabaseConfig.url,
        SupabaseConfig.publishableKey,
      );
      final filas = await db.from('estrenos').select().inFilter('id', ids);

      await NotificacionesService.inicializar(leerToqueInicial: false);
      for (final f in filas) {
        await NotificacionesService.programarEstreno(Estreno.fromMap(f));
      }
      return true;
    } catch (_) {
      return false; // Android lo reintenta más tarde
    }
  });
}

/// Registra la revisión diaria (una sola vez; si ya existe, la conserva).
Future<void> registrarRevisionDiaria() async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  await Workmanager().initialize(despachadorSegundoPlano);
  await Workmanager().registerPeriodicTask(
    _tarea,
    _tarea,
    frequency: const Duration(hours: 24),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    constraints: Constraints(networkType: NetworkType.connected),
  );
}
