/// Distribución de la sala de una función (función `sala_funcion` de Supabase).
///
/// El servidor decide el diseño y no manda su nombre: la app solo dibuja
/// filas, asientos y pasillos.
class Sala {
  final int filas;
  final int asientosPorFila;

  /// Hay un pasillo después de estos números de asiento.
  final Set<int> pasillos;

  const Sala({
    required this.filas,
    required this.asientosPorFila,
    required this.pasillos,
  });

  /// La sala de antes (A–J × 14). Solo para pruebas: si falla la red, la app
  /// no la usa de respaldo porque podría no coincidir con el servidor.
  static const clasica = Sala(
    filas: 10,
    asientosPorFila: 14,
    pasillos: {3, 11},
  );

  factory Sala.fromMap(Map<String, dynamic> m) => Sala(
    filas: m['filas'] as int,
    asientosPorFila: m['asientos_por_fila'] as int,
    pasillos: {for (final p in m['pasillos'] as List) p as int},
  );

  /// Letras de las filas: A, B, C...
  List<String> get letras => [
    for (var i = 0; i < filas; i++) String.fromCharCode(65 + i),
  ];

  /// Todos los asientos de la sala ('A1' ... 'J14').
  Set<String> get asientos => {
    for (final f in letras)
      for (var n = 1; n <= asientosPorFila; n++) '$f$n',
  };
}
