/// Próximo estreno (tabla `estrenos`).
class Estreno {
  final int id;
  final String titulo;
  final String? tituloOriginal;
  final String? sinopsis;
  final String? posterUrl;
  final String? trailerUrl;
  final DateTime fechaEstreno;
  final String? genero;

  const Estreno({
    required this.id,
    required this.titulo,
    required this.fechaEstreno,
    this.tituloOriginal,
    this.sinopsis,
    this.posterUrl,
    this.trailerUrl,
    this.genero,
  });

  factory Estreno.fromMap(Map<String, dynamic> m) => Estreno(
        id: m['id'] as int,
        titulo: m['titulo'] as String,
        tituloOriginal: m['titulo_original'] as String?,
        sinopsis: m['sinopsis'] as String?,
        posterUrl: m['poster_url'] as String?,
        trailerUrl: m['trailer_url'] as String?,
        fechaEstreno: DateTime.parse(m['fecha_estreno'] as String),
        genero: m['genero'] as String?,
      );
}
