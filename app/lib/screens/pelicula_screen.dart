import 'package:flutter/material.dart';

import '../models/cine.dart';
import '../models/pelicula.dart';
import '../theme/app_theme.dart';
import '../widgets/poster.dart';

/// Detalle de una película.
/// Fase 2: póster y datos básicos. Los horarios y el tráiler llegan en las fases 3 y 4.
class PeliculaScreen extends StatelessWidget {
  const PeliculaScreen({super.key, required this.pelicula, required this.cines});

  final Pelicula pelicula;
  final List<Cine> cines;

  @override
  Widget build(BuildContext context) {
    final p = pelicula;
    final texto = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(p.titulo, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 130, child: Poster(url: p.posterUrl)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.titulo, style: texto.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    if (p.tituloOriginal != null && p.tituloOriginal != p.titulo)
                      Text(p.tituloOriginal!, style: texto.bodyMedium?.copyWith(color: AppTheme.textoSuave, fontStyle: FontStyle.italic)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final d in [p.duracion, p.clasificacion, p.genero].whereType<String>())
                          Chip(label: Text(d), visualDensity: VisualDensity.compact),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const MensajeCentro(icono: Icons.schedule, texto: 'Aquí aparecerán los horarios de los cines cercanos (fase 3).'),
        ],
      ),
    );
  }
}
