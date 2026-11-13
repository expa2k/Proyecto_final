import 'package:flutter/material.dart';

import '../models/estreno.dart';
import '../theme/app_theme.dart';
import '../widgets/info_pelicula.dart';
import '../widgets/poster.dart';
import '../widgets/trailer.dart';

/// Detalle de un próximo estreno: tráiler, nombre en inglés, sinopsis y fecha.
/// (El botón "Avísame" para la notificación llega en la fase 6.)
class EstrenoScreen extends StatelessWidget {
  const EstrenoScreen({super.key, required this.estreno});

  final Estreno estreno;

  static const _meses = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  String get _fechaLarga {
    final f = estreno.fechaEstreno;
    return '${f.day} de ${_meses[f.month - 1]} de ${f.year}';
  }

  int get _diasFaltan {
    final hoy = DateTime.now();
    return estreno.fechaEstreno
        .difference(DateTime(hoy.year, hoy.month, hoy.day))
        .inDays;
  }

  @override
  Widget build(BuildContext context) {
    final e = estreno;
    final texto = Theme.of(context).textTheme;
    final faltan = _diasFaltan;
    return Scaffold(
      appBar: AppBar(title: Text(e.titulo, overflow: TextOverflow.ellipsis)),
      body: AnchoMaximo(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Trailer(url: e.trailerUrl),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 120, child: Poster(url: e.posterUrl)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.titulo,
                          style: texto.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.rojo.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.rojo.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.event, color: AppTheme.rojo),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Estreno',
                                      style: TextStyle(
                                        color: AppTheme.textoSuave,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      _fechaLarga,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      faltan <= 0
                                          ? '¡Ya se estrenó!'
                                          : faltan == 1
                                          ? '¡Mañana!'
                                          : 'Faltan $faltan días',
                                      style: const TextStyle(
                                        color: AppTheme.textoSuave,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            InfoPelicula(
              titulo: e.titulo,
              tituloOriginal: e.tituloOriginal,
              sinopsis: e.sinopsis,
              genero: e.genero,
            ),
          ],
        ),
      ),
    );
  }
}
