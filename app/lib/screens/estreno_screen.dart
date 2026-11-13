import 'package:flutter/material.dart';

import '../models/estreno.dart';
import '../theme/app_theme.dart';
import '../widgets/diseno_detalle.dart';
import '../widgets/info_pelicula.dart';
import '../widgets/poster.dart';
import '../widgets/trailer.dart';
import '../widgets/boton_avisame.dart';

/// Detalle de un próximo estreno: tráiler, nombre en inglés, sinopsis y fecha.
/// Con el botón "Avísame" se guarda como favorito y se programa el aviso.
class EstrenoScreen extends StatelessWidget {
  const EstrenoScreen({super.key, required this.estreno});

  final Estreno estreno;

  static const _meses = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', //
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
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
    final info = InfoPelicula(
      titulo: e.titulo,
      tituloOriginal: e.tituloOriginal,
      sinopsis: e.sinopsis,
      genero: e.genero,
    );

    return Scaffold(
      appBar: AppBar(title: Text(e.titulo, overflow: TextOverflow.ellipsis)),
      body: DisenoDetalle(
        principal: (dosColumnas) => [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Trailer(url: e.trailerUrl),
          ),
          // En computadora la sinopsis va debajo del tráiler;
          // en celular va después del póster y la fecha.
          if (dosColumnas) ...[const SizedBox(height: 8), info],
        ],
        lateral: (dosColumnas) => dosColumnas
            ? [_tarjetaLateral(context)]
            : [_encabezado(context), const SizedBox(height: 20), info],
      ),
    );
  }

  /// Celular: póster chico a la izquierda, título y fecha a la derecha.
  Widget _encabezado(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Poster(url: estreno.posterUrl)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  estreno.titulo,
                  style: texto.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _cajaFecha(),
                const SizedBox(height: 10),
                BotonAvisame(estreno: estreno, ancho: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Computadora: tarjeta con póster grande, título y fecha.
  Widget _tarjetaLateral(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(0, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Poster(url: estreno.posterUrl, radio: 16),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              estreno.titulo,
              style: texto.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _cajaFecha(),
            const SizedBox(height: 14),
            BotonAvisame(estreno: estreno, ancho: true),
          ],
        ),
      ),
    );
  }

  Widget _cajaFecha() {
    final faltan = _diasFaltan;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.rojo.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.rojo.withValues(alpha: 0.6)),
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
                  style: TextStyle(color: AppTheme.textoSuave, fontSize: 12),
                ),
                Text(
                  _fechaLarga,
                  style: const TextStyle(fontWeight: FontWeight.bold),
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
    );
  }
}
