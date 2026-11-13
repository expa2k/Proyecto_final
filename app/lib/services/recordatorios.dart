import 'compra_service.dart';
import 'favoritos_service.dart';
import 'notificaciones_service.dart';

/// Al abrir la app: vuelve a programar todos los avisos con los datos
/// más recientes de Supabase (favoritos y funciones compradas).
/// Si una fecha de estreno cambió, el aviso se mueve solo.
Future<void> sincronizarRecordatorios() async {
  await FavoritosService.instancia.cargar();
  if (!NotificacionesService.disponible) return;
  try {
    final compras = await CompraService().misCompras();
    final ahora = DateTime.now();
    for (final c in compras) {
      if (c.inicio == null || c.inicio!.isBefore(ahora)) continue;
      await NotificacionesService.programarFuncion(
        compraId: c.id,
        pelicula: c.pelicula ?? 'Tu película',
        cine: c.cine ?? 'Cinemex',
        inicio: c.inicio!,
        sala: c.sala ?? 1,
        asientos: c.asientos,
      );
    }
  } catch (_) {
    // Sin internet: los avisos ya programados siguen en el celular
  }
}
