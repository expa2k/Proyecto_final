import 'package:flutter/material.dart';

/// Acomodo de las pantallas de detalle según el ancho disponible.
///
/// - Celular / ventana angosta: una sola columna, en el orden
///   `principal` y luego `lateral`, con un ancho máximo cómodo de leer.
/// - Computadora / tableta horizontal (≥ [anchoMinimoDosColumnas]):
///   dos columnas que aprovechan toda la pantalla, cada una con su
///   propio scroll: `principal` a la izquierda (más ancha) y `lateral`
///   a la derecha.
class DisenoDetalle extends StatelessWidget {
  const DisenoDetalle({
    super.key,
    required this.principal,
    required this.lateral,
  });

  /// Contenido principal. Recibe `true` cuando se muestra a dos columnas.
  final List<Widget> Function(bool dosColumnas) principal;

  /// Contenido lateral. Recibe `true` cuando se muestra a dos columnas.
  final List<Widget> Function(bool dosColumnas) lateral;

  static const anchoMinimoDosColumnas = 1000.0;
  static const _anchoMaximoTotal = 1440.0;
  static const _anchoMaximoUnaColumna = 760.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        if (limites.maxWidth < anchoMinimoDosColumnas) {
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: _anchoMaximoUnaColumna,
              ),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [...principal(false), ...lateral(false)],
              ),
            ),
          );
        }

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _anchoMaximoTotal),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: ListView(
                      padding: const EdgeInsets.only(top: 8, bottom: 40),
                      children: principal(true),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 5,
                    child: ListView(
                      padding: const EdgeInsets.only(top: 8, bottom: 40),
                      children: lateral(true),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Título de sección ("Horarios", "Estreno"...).
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key, this.icono});

  final String texto;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
      child: Row(
        children: [
          if (icono != null) ...[
            Icon(icono, size: 22),
            const SizedBox(width: 8),
          ],
          Text(
            texto,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
