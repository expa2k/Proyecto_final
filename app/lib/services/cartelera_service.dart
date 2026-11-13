import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/cine.dart';
import '../models/estreno.dart';
import '../models/funcion.dart';
import '../models/pelicula.dart';
import 'ubicacion_service.dart';

/// Lee la cartelera desde Supabase (la llena el scraper diario).
class CarteleraService {
  CarteleraService({SupabaseClient? cliente})
    : _db = cliente ?? Supabase.instance.client;
  final SupabaseClient _db;

  /// Radio en el que un cine cuenta como "cercano".
  static const radioKm = 25.0;

  /// Si no hay cines dentro del radio, se toman los N más cercanos.
  static const minimoCines = 3;

  /// Fecha de hoy en formato AAAA-MM-DD.
  static String hoy() => DateTime.now().toIso8601String().substring(0, 10);

  /// Cines ordenados por distancia: los que están dentro de [radioKm]
  /// o, si no hay ninguno, los [minimoCines] más cercanos.
  Future<List<Cine>> cinesCercanos(Ubicacion u) async {
    final filas = await _db
        .from('cines')
        .select('id, nombre, zona, direccion, lat, lng, platino');
    final cines =
        filas
            .map(Cine.fromMap)
            .map(
              (c) => c.conDistancia(
                UbicacionService.distanciaKm(u.lat, u.lng, c.lat, c.lng),
              ),
            )
            .toList()
          ..sort((a, b) => a.distanciaKm!.compareTo(b.distanciaKm!));
    final dentro = cines.where((c) => c.distanciaKm! <= radioKm).toList();
    return dentro.isNotEmpty ? dentro : cines.take(minimoCines).toList();
  }

  /// Películas que tienen funciones de hoy en adelante en los [cines] dados.
  /// Ordenadas por cuántas funciones tienen (las más populares primero).
  Future<List<Pelicula>> peliculasEnCines(List<Cine> cines) async {
    if (cines.isEmpty) return [];
    final filas = await _db
        .from('funciones')
        .select('pelicula_id, peliculas(*)')
        .inFilter('cine_id', cines.map((c) => c.id).toList())
        .gte('fecha', hoy());

    final conteo = <int, int>{};
    final peliculas = <int, Pelicula>{};
    for (final f in filas) {
      final p = f['peliculas'];
      if (p == null) continue;
      final id = f['pelicula_id'] as int;
      conteo[id] = (conteo[id] ?? 0) + 1;
      peliculas.putIfAbsent(
        id,
        () => Pelicula.fromMap(p as Map<String, dynamic>),
      );
    }
    return peliculas.values.toList()
      ..sort((a, b) => conteo[b.id]!.compareTo(conteo[a.id]!));
  }

  /// Próximos estrenos, del más cercano al más lejano.
  Future<List<Estreno>> proximosEstrenos() async {
    final filas = await _db
        .from('estrenos')
        .select()
        .gte('fecha_estreno', hoy())
        .order(
          'fecha_estreno',
          ascending: true,
        ); // en supabase_dart el default es descendente
    return filas.map(Estreno.fromMap).toList();
  }

  /// Funciones de una película en los [cines] dados, de ahora en adelante,
  /// ordenadas por fecha y hora. Las que ya empezaron hoy no se incluyen.
  Future<List<Funcion>> funcionesDePelicula(
    int peliculaId,
    List<Cine> cines,
  ) async {
    if (cines.isEmpty) return [];
    final filas = await _db
        .from('funciones')
        .select('id, pelicula_id, cine_id, fecha, hora, version, formato, sala')
        .eq('pelicula_id', peliculaId)
        .inFilter('cine_id', cines.map((c) => c.id).toList())
        .gte('fecha', hoy())
        .order('fecha', ascending: true)
        .order('hora', ascending: true);
    final ahora = DateTime.now();
    return filas
        .map(Funcion.fromMap)
        .where((f) => f.inicio.isAfter(ahora))
        .toList();
  }

  /// Estrenos por id (para favoritos y para abrir un aviso).
  Future<List<Estreno>> estrenosPorIds(Iterable<int> ids) async {
    if (ids.isEmpty) return [];
    final filas = await _db
        .from('estrenos')
        .select()
        .inFilter('id', ids.toList())
        .order('fecha_estreno', ascending: true);
    return filas.map(Estreno.fromMap).toList();
  }
}
