import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show PendingNotificationRequest;

import '../models/estreno.dart';
import '../services/cartelera_service.dart';
import '../services/favoritos_service.dart';
import '../services/notificaciones_service.dart';
import '../theme/app_theme.dart';
import '../widgets/boton_avisame.dart';
import '../widgets/poster.dart';
import 'estreno_screen.dart';

/// Estrenos marcados con "Avísame" + prueba de notificaciones.
class MisAvisosScreen extends StatefulWidget {
  const MisAvisosScreen({super.key});

  @override
  State<MisAvisosScreen> createState() => _MisAvisosScreenState();
}

class _MisAvisosScreenState extends State<MisAvisosScreen> {
  final _favoritos = FavoritosService.instancia;
  final _cartelera = CarteleraService();

  bool _cargando = true;
  List<Estreno> _estrenos = [];
  List<PendingNotificationRequest> _pendientes = [];

  @override
  void initState() {
    super.initState();
    _favoritos.addListener(_cargar);
    _cargar();
  }

  @override
  void dispose() {
    _favoritos.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final estrenos = await _cartelera.estrenosPorIds(_favoritos.ids);
      final pendientes = await NotificacionesService.pendientes();
      if (!mounted) return;
      setState(() {
        _estrenos = estrenos;
        _pendientes = pendientes;
        _cargando = false;
      });
    } catch (_) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _probar() async {
    final permitido = await NotificacionesService.pedirPermisos();
    if (!mounted) return;
    if (!permitido) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Activa las notificaciones de la app en los ajustes del celular.',
          ),
        ),
      );
      return;
    }
    await NotificacionesService.probar(segundos: 10);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Listo: cierra la app y en 10 segundos te llega la notificación.',
        ),
      ),
    );
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis avisos')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: RefreshIndicator(
                  onRefresh: _cargar,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _tarjetaInfo(),
                      const SizedBox(height: 20),
                      const Text(
                        'Estrenos que te avisaremos',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_estrenos.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'Todavía no marcas ningún estreno.\nEn "Próximamente" toca uno y elige "Avísame un día antes".',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textoSuave),
                          ),
                        ),
                      for (final e in _estrenos) _TarjetaAviso(estreno: e),
                      if (NotificacionesService.disponible) ...[
                        const SizedBox(height: 20),
                        Text(
                          'Avisos programados en este celular: ${_pendientes.length}',
                          style: const TextStyle(
                            color: AppTheme.textoSuave,
                            fontSize: 13,
                          ),
                        ),
                        for (final p in _pendientes)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '• ${p.title ?? ''}',
                              style: const TextStyle(
                                color: AppTheme.textoSuave,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _tarjetaInfo() {
    if (!NotificacionesService.disponible) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.amber),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tus favoritos se guardan aquí, pero las notificaciones solo llegan en la app de Android.',
                style: TextStyle(fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.notifications_active, color: AppTheme.rojo),
                SizedBox(width: 8),
                Text(
                  '¿Cómo funciona?',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '• Un día antes de cada estreno marcado te llega un aviso a las 10:00 am.\n'
              '• Cuando compras boletos te recordamos el día de la función y 1 hora antes.\n'
              '• Llegan aunque la app esté cerrada.',
              style: TextStyle(color: AppTheme.textoSuave, height: 1.5),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _probar,
              icon: const Icon(Icons.send),
              label: const Text('Probar notificación (10 s)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaAviso extends StatelessWidget {
  const _TarjetaAviso({required this.estreno});
  final Estreno estreno;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => EstrenoScreen(estreno: estreno)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                child: Poster(url: estreno.posterUrl, radio: 6),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      estreno.titulo,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    BotonAvisame(estreno: estreno),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
