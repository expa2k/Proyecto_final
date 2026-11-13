import 'package:flutter/material.dart';

import '../models/estreno.dart';
import '../services/favoritos_service.dart';
import '../services/notificaciones_service.dart';
import '../theme/app_theme.dart';

/// Botón "Avísame" de un próximo estreno: lo guarda como favorito y
/// programa la notificación un día antes del estreno.
class BotonAvisame extends StatefulWidget {
  const BotonAvisame({super.key, required this.estreno, this.ancho = false});

  final Estreno estreno;

  /// Ocupa todo el ancho disponible.
  final bool ancho;

  @override
  State<BotonAvisame> createState() => _BotonAvisameState();
}

class _BotonAvisameState extends State<BotonAvisame> {
  final _favoritos = FavoritosService.instancia;
  bool _trabajando = false;

  static const _meses = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  Future<void> _tocar() async {
    setState(() => _trabajando = true);
    String mensaje;
    try {
      mensaje = await _favoritos.alternar(widget.estreno);
    } catch (_) {
      mensaje = 'No se pudo guardar. Revisa tu conexión.';
    }
    if (!mounted) return;
    setState(() => _trabajando = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _favoritos,
      builder: (context, _) {
        final activo = _favoritos.esFavorito(widget.estreno.id);
        final faltan = widget.estreno.fechaEstreno
            .difference(DateUtils.dateOnly(DateTime.now()))
            .inDays;
        if (faltan <= 0 && !activo) {
          return const SizedBox.shrink(); // ya se estrenó
        }

        final aviso = NotificacionesService.momentoAvisoEstreno(widget.estreno);
        final textoActivo =
            'Te avisaremos el ${aviso.day} ${_meses[aviso.month - 1]}';
        final icono = _trabajando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(
                activo ? Icons.notifications_active : Icons.notifications_none,
              );

        final boton = activo
            ? OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: AppTheme.rojo),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                onPressed: _trabajando ? null : _tocar,
                icon: icono,
                label: Text(textoActivo),
              )
            : FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                onPressed: _trabajando ? null : _tocar,
                icon: icono,
                label: const Text('Avísame un día antes'),
              );
        return widget.ancho
            ? SizedBox(width: double.infinity, child: boton)
            : boton;
      },
    );
  }
}
