import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Imagen del póster con un recuadro de respaldo si no carga.
class Poster extends StatelessWidget {
  const Poster({super.key, required this.url, this.radio = 12});

  final String? url;
  final double radio;

  @override
  Widget build(BuildContext context) {
    final respaldo = Container(
      color: AppTheme.superficie,
      alignment: Alignment.center,
      child: const Icon(
        Icons.local_movies_outlined,
        size: 40,
        color: AppTheme.textoSuave,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: url == null
            ? respaldo
            : Image.network(
                url!,
                fit: BoxFit.cover,
                // En web, los pósters de Cinemex no permiten CORS; con esto
                // el navegador los muestra con una etiqueta <img> normal.
                webHtmlElementStrategy: kIsWeb
                    ? WebHtmlElementStrategy.prefer
                    : WebHtmlElementStrategy.never,
                loadingBuilder: (_, child, progreso) =>
                    progreso == null ? child : respaldo,
                errorBuilder: (_, _, _) => respaldo,
              ),
      ),
    );
  }
}

/// Tarjeta de película para la cuadrícula: póster + título + etiqueta opcional.
class TarjetaPelicula extends StatelessWidget {
  const TarjetaPelicula({
    super.key,
    required this.titulo,
    required this.posterUrl,
    this.subtitulo,
    this.etiqueta,
    this.marcado = false,
    this.onTap,
  });

  final String titulo;
  final String? posterUrl;
  final String? subtitulo;
  final String? etiqueta;

  /// Muestra una campanita (estreno marcado con "Avísame").
  final bool marcado;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Poster(url: posterUrl),
              if (marcado)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: AppTheme.rojo,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              if (etiqueta != null)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.rojo,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      etiqueta!,
                      style: texto.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            titulo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: texto.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (subtitulo != null)
            Text(
              subtitulo!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: texto.bodySmall?.copyWith(color: AppTheme.textoSuave),
            ),
        ],
      ),
    );
  }
}

/// Cuadrícula que se adapta al ancho: 2 columnas en celular, más en pantallas grandes.
class CuadriculaPeliculas extends StatelessWidget {
  const CuadriculaPeliculas({
    super.key,
    required this.cantidad,
    required this.constructor,
  });

  final int cantidad;
  final Widget Function(BuildContext, int) constructor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        // Celular: 2 columnas. Computadora: tarjetas un poco más grandes
        // y más separadas, en tantas columnas como quepan.
        final ancho = limites.maxWidth >= 1000;
        return GridView.builder(
          padding: EdgeInsets.fromLTRB(
            ancho ? 24 : 16,
            12,
            ancho ? 24 : 16,
            24,
          ),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: ancho ? 220 : 190,
            mainAxisSpacing: ancho ? 28 : 20,
            crossAxisSpacing: ancho ? 22 : 14,
            childAspectRatio: 0.52,
          ),
          itemCount: cantidad,
          itemBuilder: constructor,
        );
      },
    );
  }
}

/// Mensaje centrado para estados vacíos o de error.
class MensajeCentro extends StatelessWidget {
  const MensajeCentro({
    super.key,
    required this.icono,
    required this.texto,
    this.accion,
    this.onAccion,
  });

  final IconData icono;
  final String texto;
  final String? accion;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 56, color: AppTheme.textoSuave),
            const SizedBox(height: 12),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textoSuave),
            ),
            if (accion != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAccion, child: Text(accion!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Centra el contenido y limita su ancho para que en pantallas grandes
/// (computadora) no se vea todo estirado. En celular no cambia nada.
class AnchoMaximo extends StatelessWidget {
  const AnchoMaximo({super.key, required this.child, this.ancho = 760});

  final Widget child;
  final double ancho;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: ancho),
      child: child,
    ),
  );
}
