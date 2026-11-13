import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/cine.dart';
import '../models/compra.dart';
import '../models/funcion.dart';
import '../models/pelicula.dart';
import '../theme/app_theme.dart';
import '../widgets/poster.dart';
import 'compra_screen.dart' show fechaLarga, pesos;
import 'mis_boletos_screen.dart';

/// Confirmación de compra: boleto digital con código QR.
class BoletoScreen extends StatelessWidget {
  const BoletoScreen({
    super.key,
    required this.compra,
    this.pelicula,
    this.cine,
    this.funcion,
    this.tipos = const [],
  });

  final Compra compra;

  // Datos para mostrar. Si vienen de "Mis boletos", se toman de la compra.
  final Pelicula? pelicula;
  final Cine? cine;
  final Funcion? funcion;
  final List<TipoBoleto> tipos;

  @override
  Widget build(BuildContext context) {
    final titulo = pelicula?.titulo ?? compra.pelicula ?? 'Película';
    final poster = pelicula?.posterUrl ?? compra.posterUrl;
    final nombreCine = cine?.nombre ?? compra.cine ?? '';
    final inicio = funcion?.inicio ?? compra.inicio;
    final sala = funcion?.sala ?? compra.sala;
    final tipo =
        funcion?.tipo ??
        [compra.version, compra.formato].whereType<String>().join(' · ');
    final nombres = {for (final t in tipos) t.id: t.nombre};
    final recienComprado = pelicula != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Tu boleto')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (recienComprado) ...[
                const Icon(
                  Icons.check_circle,
                  color: Colors.greenAccent,
                  size: 56,
                ),
                const SizedBox(height: 8),
                const Text(
                  '¡Compra exitosa!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const Text(
                  'Muestra este código en la entrada de la sala',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textoSuave),
                ),
                const SizedBox(height: 20),
              ],
              Card(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 80,
                            child: Poster(url: poster, radio: 8),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  titulo,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  nombreCine,
                                  style: const TextStyle(
                                    color: AppTheme.textoSuave,
                                  ),
                                ),
                                if (inicio != null)
                                  Text(
                                    '${fechaLarga(inicio)} · ${_hora(inicio)}',
                                    style: const TextStyle(
                                      color: AppTheme.textoSuave,
                                    ),
                                  ),
                                Text(
                                  [
                                    'Sala ${sala ?? '-'}',
                                    tipo,
                                  ].where((s) => s.isNotEmpty).join(' · '),
                                  style: const TextStyle(
                                    color: AppTheme.textoSuave,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _LineaCorte(),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: QrImageView(
                              data: 'CARTELERA-CINEMEX:${compra.id}',
                              size: 180,
                              backgroundColor: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Folio ${compra.folio}',
                            style: const TextStyle(
                              letterSpacing: 2,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 18),
                          _dato('Asientos', compra.asientos.join(', ')),
                          for (final e in compra.boletos.entries)
                            _dato(
                              'Boletos',
                              '${e.value} × ${nombres[e.key] ?? _nombreTipo(e.key)}',
                            ),
                          const Divider(height: 24),
                          _dato(
                            'Total pagado',
                            pesos(compra.total),
                            fuerte: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (recienComprado) ...[
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const MisBoletosScreen()),
                  ),
                  icon: const Icon(Icons.confirmation_number_outlined),
                  label: const Text('Ver mis boletos'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Volver a la película'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _hora(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  static String _nombreTipo(String id) => switch (id) {
    'nino' => 'Niño',
    'adulto_mayor' => 'Adulto mayor',
    'estudiante' => 'Estudiante',
    _ => 'Adulto',
  };

  Widget _dato(String etiqueta, String valor, {bool fuerte = false}) {
    final estilo = TextStyle(
      fontWeight: fuerte ? FontWeight.bold : FontWeight.normal,
      fontSize: fuerte ? 17 : 14,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              etiqueta,
              style: const TextStyle(color: AppTheme.textoSuave),
            ),
          ),
          Text(valor, style: estilo),
        ],
      ),
    );
  }
}

/// Línea punteada con muescas, como un boleto de papel.
class _LineaCorte extends StatelessWidget {
  const _LineaCorte();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Row(
        children: [
          const _Muesca(izquierda: true),
          Expanded(
            child: LayoutBuilder(
              builder: (_, l) => Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  (l.maxWidth / 10).floor(),
                  (_) => Container(
                    width: 5,
                    height: 1.5,
                    color: AppTheme.textoSuave.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ),
          ),
          const _Muesca(izquierda: false),
        ],
      ),
    );
  }
}

class _Muesca extends StatelessWidget {
  const _Muesca({required this.izquierda});
  final bool izquierda;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 20,
    decoration: BoxDecoration(
      color: AppTheme.fondo,
      borderRadius: izquierda
          ? const BorderRadius.horizontal(right: Radius.circular(10))
          : const BorderRadius.horizontal(left: Radius.circular(10)),
    ),
  );
}
