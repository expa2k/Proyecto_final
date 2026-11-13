/// Película en cartelera (tabla `peliculas`).
class Pelicula {
  final int id;
  final String titulo;
  final String? tituloOriginal;
  final String? sinopsis;
  final String? posterUrl;
  final String? trailerUrl;
  final String? duracion;
  final String? clasificacion;
  final String? genero;
  final String? director;
  final String? actores;

  const Pelicula({
    required this.id,
    required this.titulo,
    this.tituloOriginal,
    this.sinopsis,
    this.posterUrl,
    this.trailerUrl,
    this.duracion,
    this.clasificacion,
    this.genero,
    this.director,
    this.actores,
  });

  factory Pelicula.fromMap(Map<String, dynamic> m) => Pelicula(
        id: m['id'] as int,
        titulo: m['titulo'] as String,
        tituloOriginal: m['titulo_original'] as String?,
        sinopsis: m['sinopsis'] as String?,
        posterUrl: m['poster_url'] as String?,
        trailerUrl: m['trailer_url'] as String?,
        duracion: m['duracion'] as String?,
        clasificacion: m['clasificacion'] as String?,
        genero: m['genero'] as String?,
        director: m['director'] as String?,
        actores: m['actores'] as String?,
      );
}
