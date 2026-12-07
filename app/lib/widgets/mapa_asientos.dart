import 'package:flutter/material.dart';

import '../models/sala.dart';
import '../theme/app_theme.dart';

/// Mapa de la sala: pantalla arriba y las filas, asientos y pasillos de la
/// sala de la función (el diseño lo decide el servidor).
/// Se escala solo para caber en cualquier ancho (celular o computadora).
class MapaAsientos extends StatelessWidget {
  const MapaAsientos({
    super.key,
    required this.sala,
    required this.ocupados,
    required this.elegidos,
    required this.onTocar,
  });

  final Sala sala;
  final Set<String> ocupados;
  final Set<String> elegidos;
  final ValueChanged<String> onTocar;

  static const _tam = 30.0;
  static const _sep = 5.0;
  static const _anchoLetra = 22.0;
  static const _anchoPasillo = _tam * 0.7;

  /// Ancho del mapa a tamaño completo. Si la pantalla es más angosta,
  /// el mapa se encoge y conviene pellizcarlo.
  double get _anchoMapa =>
      2 * _anchoLetra +
      sala.asientosPorFila * (_tam + _sep) +
      sala.pasillos.length * _anchoPasillo;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _pantalla(),
        const SizedBox(height: 18),
        // En celular la sala se encoge para caber; se puede pellizcar
        // para acercarla y tocar los asientos más fácil.
        InteractiveViewer(
          minScale: 1,
          maxScale: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                for (final fila in sala.letras)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: _sep / 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _letra(fila),
                        for (var n = 1; n <= sala.asientosPorFila; n++) ...[
                          _asiento('$fila$n', n),
                          if (sala.pasillos.contains(n))
                            const SizedBox(width: _anchoPasillo),
                        ],
                        _letra(fila),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (_, l) => l.maxWidth < _anchoMapa
              ? const Text(
                  'Pellizca la sala para acercarla',
                  style: TextStyle(color: AppTheme.textoSuave, fontSize: 11),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 12),
        const Wrap(
          spacing: 18,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _Leyenda(
              color: Colors.transparent,
              borde: AppTheme.textoSuave,
              texto: 'Disponible',
            ),
            _Leyenda(
              color: AppTheme.rojo,
              borde: AppTheme.rojo,
              texto: 'Tu elección',
            ),
            _Leyenda(
              color: Color(0xFF3A3A44),
              borde: Color(0xFF3A3A44),
              texto: 'Ocupado',
            ),
          ],
        ),
      ],
    );
  }

  Widget _pantalla() => Column(
    children: [
      Container(
        height: 6,
        margin: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: LinearGradient(
            colors: [
              Colors.transparent,
              AppTheme.rojo.withValues(alpha: 0.9),
              Colors.transparent,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.rojo.withValues(alpha: 0.5),
              blurRadius: 18,
            ),
          ],
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'PANTALLA',
        style: TextStyle(
          color: AppTheme.textoSuave,
          fontSize: 11,
          letterSpacing: 4,
        ),
      ),
    ],
  );

  Widget _letra(String fila) => SizedBox(
    width: _anchoLetra,
    child: Text(
      fila,
      textAlign: TextAlign.center,
      style: const TextStyle(color: AppTheme.textoSuave, fontSize: 12),
    ),
  );

  Widget _asiento(String id, int numero) {
    final ocupado = ocupados.contains(id);
    final elegido = elegidos.contains(id);
    final Color fondo;
    final Color borde;
    if (ocupado) {
      fondo = const Color(0xFF3A3A44);
      borde = fondo;
    } else if (elegido) {
      fondo = AppTheme.rojo;
      borde = AppTheme.rojo;
    } else {
      fondo = Colors.transparent;
      borde = AppTheme.textoSuave;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _sep / 2),
      child: Tooltip(
        message: ocupado ? '$id · ocupado' : id,
        waitDuration: const Duration(milliseconds: 400),
        child: InkWell(
          onTap: ocupado ? null : () => onTocar(id),
          borderRadius: BorderRadius.circular(7),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: _tam,
            height: _tam,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fondo,
              border: Border.all(color: borde, width: 1.4),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(9),
                bottom: Radius.circular(4),
              ),
            ),
            child: ocupado
                ? const Icon(Icons.close, size: 14, color: Color(0xFF6B6B78))
                : Text(
                    '$numero',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: elegido ? FontWeight.bold : FontWeight.normal,
                      color: elegido ? Colors.white : AppTheme.textoSuave,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda({
    required this.color,
    required this.borde,
    required this.texto,
  });
  final Color color;
  final Color borde;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: borde, width: 1.4),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 6),
      Text(
        texto,
        style: const TextStyle(fontSize: 12, color: AppTheme.textoSuave),
      ),
    ],
  );
}
