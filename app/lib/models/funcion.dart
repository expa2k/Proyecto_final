/// Una función (horario) de una película en un cine (tabla `funciones`).
class Funcion {
  final int id;
  final int peliculaId;
  final int cineId;

  /// Fecha y hora de inicio, en hora local.
  final DateTime inicio;
  final String? version; // Español, Subtitulada, 3D...
  final String? formato; // Tradicional, Confort, Premium, Platino...
  final int sala;

  const Funcion({
    required this.id,
    required this.peliculaId,
    required this.cineId,
    required this.inicio,
    required this.sala,
    this.version,
    this.formato,
  });

  factory Funcion.fromMap(Map<String, dynamic> m) => Funcion(
        id: m['id'] as int,
        peliculaId: m['pelicula_id'] as int,
        cineId: m['cine_id'] as int,
        // fecha "2026-11-13" + hora "21:10:00" -> DateTime local
        inicio: DateTime.parse('${m['fecha']}T${m['hora']}'),
        version: m['version'] as String?,
        formato: m['formato'] as String?,
        sala: m['sala'] as int? ?? 1,
      );

  /// Solo la fecha (sin hora), para agrupar por día.
  DateTime get dia => DateTime(inicio.year, inicio.month, inicio.day);

  /// "9:10 PM"
  String get horaTexto {
    final h = inicio.hour % 12 == 0 ? 12 : inicio.hour % 12;
    final m = inicio.minute.toString().padLeft(2, '0');
    return '$h:$m ${inicio.hour < 12 ? 'AM' : 'PM'}';
  }

  /// "Español · Confort"
  String get tipo => [version, formato].whereType<String>().join(' · ');
}
