/// Tipo de boleto con su precio (tabla `tipos_boleto`).
class TipoBoleto {
  final String id; // adulto, nino, estudiante, adulto_mayor
  final String nombre;
  final double precio;

  const TipoBoleto({
    required this.id,
    required this.nombre,
    required this.precio,
  });

  factory TipoBoleto.fromMap(Map<String, dynamic> m) => TipoBoleto(
    id: m['id'] as String,
    nombre: m['nombre'] as String,
    precio: (m['precio'] as num).toDouble(),
  );
}

/// Una compra ya hecha (tabla `compras`, con datos de la función).
class Compra {
  final String id;
  final int funcionId;
  final Map<String, int> boletos;
  final List<String> asientos;
  final double total;
  final DateTime creadoEn;

  // Datos de la función (vienen con un join, pueden faltar)
  final String? pelicula;
  final String? posterUrl;
  final String? cine;
  final DateTime? inicio;
  final int? sala;
  final String? version;
  final String? formato;

  const Compra({
    required this.id,
    required this.funcionId,
    required this.boletos,
    required this.asientos,
    required this.total,
    required this.creadoEn,
    this.pelicula,
    this.posterUrl,
    this.cine,
    this.inicio,
    this.sala,
    this.version,
    this.formato,
  });

  factory Compra.fromMap(Map<String, dynamic> m) {
    final f = m['funciones'] as Map<String, dynamic>?;
    final p = f?['peliculas'] as Map<String, dynamic>?;
    final c = f?['cines'] as Map<String, dynamic>?;
    return Compra(
      id: m['id'] as String,
      funcionId: m['funcion_id'] as int,
      boletos: (m['boletos'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as num).toInt()),
      ),
      asientos: (m['asientos'] as List).cast<String>(),
      total: (m['total'] as num).toDouble(),
      creadoEn: DateTime.parse(m['creado_en'] as String).toLocal(),
      pelicula: p?['titulo'] as String?,
      posterUrl: p?['poster_url'] as String?,
      cine: c?['nombre'] as String?,
      inicio: f == null ? null : DateTime.parse('${f['fecha']}T${f['hora']}'),
      sala: f?['sala'] as int?,
      version: f?['version'] as String?,
      formato: f?['formato'] as String?,
    );
  }

  /// Código corto para mostrar en el boleto (primeros 8 caracteres del id).
  String get folio => id.substring(0, 8).toUpperCase();

  int get cantidad => boletos.values.fold(0, (a, b) => a + b);
}
