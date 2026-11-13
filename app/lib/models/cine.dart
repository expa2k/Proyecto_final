/// Un cine de Cinemex (viene de la tabla `cines` en Supabase).
class Cine {
  final int id;
  final String nombre;
  final String? zona;
  final String? direccion;
  final double lat;
  final double lng;
  final bool platino;

  /// Distancia al usuario en kilómetros (se calcula en la app).
  final double? distanciaKm;

  const Cine({
    required this.id,
    required this.nombre,
    required this.lat,
    required this.lng,
    this.zona,
    this.direccion,
    this.platino = false,
    this.distanciaKm,
  });

  factory Cine.fromMap(Map<String, dynamic> m) => Cine(
        id: m['id'] as int,
        nombre: m['nombre'] as String,
        zona: m['zona'] as String?,
        direccion: m['direccion'] as String?,
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
        platino: m['platino'] as bool? ?? false,
      );

  Cine conDistancia(double km) => Cine(
        id: id,
        nombre: nombre,
        zona: zona,
        direccion: direccion,
        lat: lat,
        lng: lng,
        platino: platino,
        distanciaKm: km,
      );

  String get distanciaTexto {
    final d = distanciaKm;
    if (d == null) return '';
    return d < 1 ? '${(d * 1000).round()} m' : '${d.toStringAsFixed(1)} km';
  }
}
