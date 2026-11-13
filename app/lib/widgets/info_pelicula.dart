import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Bloque con título original (nombre en inglés), sinopsis y ficha técnica.
class InfoPelicula extends StatelessWidget {
  const InfoPelicula({
    super.key,
    required this.titulo,
    this.tituloOriginal,
    this.sinopsis,
    this.director,
    this.actores,
    this.genero,
  });

  final String titulo;
  final String? tituloOriginal;
  final String? sinopsis;
  final String? director;
  final String? actores;
  final String? genero;

  @override
  Widget build(BuildContext context) {
    final ficha = <(String, String)>[
      if (genero != null && genero!.isNotEmpty) ('Género', genero!),
      if (director != null && director!.isNotEmpty) ('Director', director!),
      if (actores != null && actores!.isNotEmpty) ('Actores', actores!),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tituloOriginal != null && tituloOriginal!.isNotEmpty) ...[
            const _Etiqueta('Título original'),
            Row(
              children: [
                const Icon(Icons.translate, size: 18, color: AppTheme.rojo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tituloOriginal!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
          const _Etiqueta('Sinopsis'),
          _Sinopsis(texto: sinopsis),
          if (ficha.isNotEmpty) ...[
            const SizedBox(height: 20),
            for (final (nombre, valor) in ficha)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 80,
                      child: Text(
                        nombre,
                        style: const TextStyle(
                          color: AppTheme.textoSuave,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(valor, style: const TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      texto.toUpperCase(),
      style: const TextStyle(
        color: AppTheme.textoSuave,
        fontSize: 12,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Sinopsis que se recorta a 4 líneas con "Leer más".
class _Sinopsis extends StatefulWidget {
  const _Sinopsis({required this.texto});
  final String? texto;

  @override
  State<_Sinopsis> createState() => _SinopsisState();
}

class _SinopsisState extends State<_Sinopsis> {
  bool _completa = false;

  @override
  Widget build(BuildContext context) {
    final texto = widget.texto?.trim();
    if (texto == null || texto.isEmpty) {
      return const Text(
        'Sin sinopsis disponible.',
        style: TextStyle(color: AppTheme.textoSuave),
      );
    }
    const estilo = TextStyle(height: 1.45);
    return LayoutBuilder(
      builder: (context, limites) {
        final medidor = TextPainter(
          text: TextSpan(
            text: texto,
            style: DefaultTextStyle.of(context).style.merge(estilo),
          ),
          maxLines: 4,
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: limites.maxWidth);
        final esLarga = medidor.didExceedMaxLines;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              texto,
              style: estilo,
              maxLines: _completa ? null : 4,
              overflow: _completa ? null : TextOverflow.fade,
            ),
            if (esLarga)
              TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: AppTheme.rojo,
                ),
                onPressed: () => setState(() => _completa = !_completa),
                child: Text(_completa ? 'Leer menos' : 'Leer más'),
              ),
          ],
        );
      },
    );
  }
}
