import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/compra.dart';
import '../models/sala.dart';
import 'sesion_service.dart';

/// Error de compra con un mensaje listo para mostrar al usuario.
class CompraException implements Exception {
  CompraException(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

/// Compra simulada de boletos.
/// Toda la validación (precios, asientos libres, cantidad) la hace el
/// servidor en la función `comprar_boletos` de Supabase.
class CompraService {
  CompraService({SupabaseClient? cliente})
    : _db = cliente ?? Supabase.instance.client;
  final SupabaseClient _db;

  static const maximoBoletos = 10;

  Future<List<TipoBoleto>> tiposBoleto() async {
    final filas = await _db
        .from('tipos_boleto')
        .select()
        .order('orden', ascending: true);
    return filas.map(TipoBoleto.fromMap).toList();
  }

  /// Distribución de la sala de una función. La decide el servidor
  /// (fija por función); falla si la función no existe.
  Future<Sala> sala(int funcionId) async {
    final res = await _db.rpc(
      'sala_funcion',
      params: {'p_funcion_id': funcionId},
    );
    if (res == null) throw StateError('La función no existe');
    return Sala.fromMap(res as Map<String, dynamic>);
  }

  /// Asientos vendidos (reales + simulados) de una función.
  Future<Set<String>> asientosNoDisponibles(int funcionId) async {
    final res = await _db.rpc(
      'asientos_no_disponibles',
      params: {'p_funcion_id': funcionId},
    );
    return (res as List)
        .map((e) => e is Map ? e.values.first as String : e as String)
        .toSet();
  }

  /// Hace la compra en el servidor y regresa la compra creada.
  Future<Compra> comprar({
    required int funcionId,
    required Map<String, int> boletos,
    required List<String> asientos,
  }) async {
    if (!SesionService.haySesion) {
      throw CompraException('Inicia sesión para comprar boletos.');
    }
    try {
      final res = await _db.rpc(
        'comprar_boletos',
        params: {
          'p_funcion_id': funcionId,
          'p_boletos': {
            for (final e in boletos.entries)
              if (e.value > 0) e.key: e.value,
          },
          'p_asientos': asientos,
        },
      );
      return Compra.fromMap(res as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      // El servidor manda mensajes ya en español
      throw CompraException(e.message);
    }
  }

  /// Compras del usuario actual, de la más reciente a la más vieja.
  Future<List<Compra>> misCompras() async {
    if (!SesionService.haySesion) return [];
    final filas = await _db
        .from('compras')
        .select(
          '*, funciones(fecha, hora, sala, version, formato, peliculas(titulo, poster_url), cines(nombre))',
        )
        .order('creado_en', ascending: false);
    return filas.map(Compra.fromMap).toList();
  }

  /// Una compra del usuario actual por id (para abrir un recordatorio).
  Future<Compra?> compraPorId(String id) async {
    final todas = await misCompras();
    for (final c in todas) {
      if (c.id == id) return c;
    }
    return null;
  }
}
