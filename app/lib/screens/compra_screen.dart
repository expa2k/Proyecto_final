import 'dart:async';

import 'package:flutter/material.dart';

import '../models/cine.dart';
import '../models/compra.dart';
import '../models/funcion.dart';
import '../models/pelicula.dart';
import '../models/sala.dart';
import '../services/compra_service.dart';
import '../services/notificaciones_service.dart';
import '../theme/app_theme.dart';
import '../widgets/mapa_asientos.dart';
import '../widgets/poster.dart';
import 'boleto_screen.dart';

/// Compra simulada en 3 pasos: 1) tipos de boleto, 2) asientos, 3) pago.
class CompraScreen extends StatefulWidget {
  const CompraScreen({
    super.key,
    required this.pelicula,
    required this.cine,
    required this.funcion,
  });

  final Pelicula pelicula;
  final Cine cine;
  final Funcion funcion;

  @override
  State<CompraScreen> createState() => _CompraScreenState();
}

class _CompraScreenState extends State<CompraScreen> {
  final _servicio = CompraService();

  bool _cargando = true;
  String? _error;
  bool _pagando = false;
  int _paso = 0;

  List<TipoBoleto> _tipos = [];
  Set<String> _ocupados = {};
  Sala? _sala;
  final Map<String, int> _cantidades = {};
  final Set<String> _elegidos = {};

  static const _pasos = ['Boletos', 'Asientos', 'Pago'];

  int get _totalBoletos => _cantidades.values.fold(0, (a, b) => a + b);
  double get _total =>
      _tipos.fold(0, (s, t) => s + t.precio * (_cantidades[t.id] ?? 0));

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await Future.wait([
        _servicio.tiposBoleto(),
        _servicio.asientosNoDisponibles(widget.funcion.id),
        _servicio.sala(widget.funcion.id),
      ]);
      if (!mounted) return;
      setState(() {
        _tipos = r[0] as List<TipoBoleto>;
        _ocupados = r[1] as Set<String>;
        _sala = r[2] as Sala;
        _elegidos.removeAll(_ocupados);
        _elegidos.retainAll(_sala!.asientos);
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar la sala. Revisa tu conexión.';
        _cargando = false;
      });
    }
  }

  void _cambiarCantidad(TipoBoleto t, int delta) {
    final actual = _cantidades[t.id] ?? 0;
    final nuevo = actual + delta;
    if (nuevo < 0 ||
        (delta > 0 && _totalBoletos >= CompraService.maximoBoletos)) {
      return;
    }
    setState(() {
      _cantidades[t.id] = nuevo;
      // Si ahora hay menos boletos que asientos elegidos, soltar los últimos
      while (_elegidos.length > _totalBoletos) {
        _elegidos.remove(_elegidos.last);
      }
    });
  }

  void _tocarAsiento(String id) {
    setState(() {
      if (_elegidos.contains(id)) {
        _elegidos.remove(id);
      } else if (_elegidos.length < _totalBoletos) {
        _elegidos.add(id);
      } else if (_totalBoletos == 1) {
        // Con un solo boleto, tocar otro asiento lo cambia directamente
        _elegidos
          ..clear()
          ..add(id);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Ya elegiste tus $_totalBoletos asientos. Quita uno para cambiarlo.',
              ),
            ),
          );
      }
    });
  }

  bool get _puedeAvanzar => switch (_paso) {
    0 => _totalBoletos > 0,
    1 => _elegidos.length == _totalBoletos,
    _ => !_pagando,
  };

  Future<void> _siguiente() async {
    if (!_puedeAvanzar) return;
    if (_paso < 2) {
      setState(() => _paso++);
      return;
    }
    setState(() => _pagando = true);
    try {
      final asientos = _elegidos.toList()..sort(_ordenAsiento);
      final compra = await _servicio.comprar(
        funcionId: widget.funcion.id,
        boletos: Map.of(_cantidades),
        asientos: asientos,
      );
      // Recordatorios de la función (solo en Android; no detienen la compra)
      unawaited(_programarRecordatorios(compra));
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => BoletoScreen(
            compra: compra,
            pelicula: widget.pelicula,
            cine: widget.cine,
            funcion: widget.funcion,
            tipos: _tipos,
          ),
        ),
      );
    } on CompraException catch (e) {
      if (!mounted) return;
      setState(() => _pagando = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.mensaje)));
      if (e.mensaje.contains('asientos ya fue vendido')) {
        // Alguien más ganó el asiento: recargar la sala y regresar al mapa
        await _cargar();
        if (mounted) setState(() => _paso = 1);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _pagando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo completar la compra. Intenta de nuevo.'),
        ),
      );
    }
  }

  /// Recordatorios de la función (solo en Android; nunca detienen la compra).
  Future<void> _programarRecordatorios(Compra compra) async {
    try {
      if (!await NotificacionesService.pedirPermisos()) return;
      await NotificacionesService.programarFuncion(
        compraId: compra.id,
        pelicula: widget.pelicula.titulo,
        cine: widget.cine.nombre,
        inicio: widget.funcion.inicio,
        sala: widget.funcion.sala,
        asientos: compra.asientos,
      );
    } catch (_) {}
  }

  void _atras() {
    if (_paso == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() => _paso--);
    }
  }

  static int _ordenAsiento(String a, String b) {
    final c = a[0].compareTo(b[0]);
    return c != 0
        ? c
        : int.parse(a.substring(1)).compareTo(int.parse(b.substring(1)));
  }

  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _paso == 0,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) _atras();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: _atras),
          title: const Text('Comprar boletos'),
        ),
        body: _cargando
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? MensajeCentro(
                icono: Icons.wifi_off,
                texto: _error!,
                accion: 'Reintentar',
                onAccion: _cargar,
              )
            : LayoutBuilder(
                builder: (context, limites) => limites.maxWidth >= 1000
                    ? _disenoAncho()
                    : _disenoAngosto(),
              ),
      ),
    );
  }

  /// Celular: contenido con scroll y barra inferior con total y botón.
  Widget _disenoAngosto() {
    return Column(
      children: [
        _indicadorPasos(),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _resumenFuncion(compacto: true),
                  const SizedBox(height: 16),
                  _contenidoPaso(),
                ],
              ),
            ),
          ),
        ),
        _barraInferior(),
      ],
    );
  }

  /// Computadora: contenido a la izquierda, resumen fijo a la derecha.
  Widget _disenoAncho() {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 7,
                child: ListView(
                  padding: const EdgeInsets.only(top: 8, bottom: 40),
                  children: [
                    _indicadorPasos(),
                    const SizedBox(height: 8),
                    _contenidoPaso(),
                  ],
                ),
              ),
              const SizedBox(width: 28),
              SizedBox(
                width: 380,
                child: ListView(
                  padding: const EdgeInsets.only(top: 16, bottom: 40),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _resumenFuncion(compacto: false),
                            const Divider(height: 32),
                            _desglose(),
                            const SizedBox(height: 20),
                            _botonPrincipal(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _indicadorPasos() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          for (var i = 0; i < _pasos.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  color: i <= _paso ? AppTheme.rojo : AppTheme.superficie,
                ),
              ),
            CircleAvatar(
              radius: 14,
              backgroundColor: i <= _paso ? AppTheme.rojo : AppTheme.superficie,
              child: i < _paso
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : Text(
                      '${i + 1}',
                      style: const TextStyle(fontSize: 13, color: Colors.white),
                    ),
            ),
            const SizedBox(width: 6),
            Text(
              _pasos[i],
              style: TextStyle(
                fontWeight: i == _paso ? FontWeight.bold : FontWeight.normal,
                color: i <= _paso ? Colors.white : AppTheme.textoSuave,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _resumenFuncion({required bool compacto}) {
    final f = widget.funcion;
    final datos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.pelicula.titulo,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        _linea(Icons.theaters, widget.cine.nombre),
        _linea(Icons.event, '${fechaLarga(f.inicio)} · ${f.horaTexto}'),
        _linea(
          Icons.meeting_room_outlined,
          ['Sala ${f.sala}', f.tipo].where((s) => s.isNotEmpty).join(' · '),
        ),
      ],
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: compacto ? 64 : 90,
          child: Poster(url: widget.pelicula.posterUrl, radio: 8),
        ),
        const SizedBox(width: 14),
        Expanded(child: datos),
      ],
    );
  }

  Widget _linea(IconData icono, String texto) => Padding(
    padding: const EdgeInsets.only(top: 3),
    child: Row(
      children: [
        Icon(icono, size: 15, color: AppTheme.textoSuave),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(color: AppTheme.textoSuave, fontSize: 13),
          ),
        ),
      ],
    ),
  );

  Widget _contenidoPaso() => switch (_paso) {
    0 => _pasoBoletos(),
    1 => _pasoAsientos(),
    _ => _pasoPago(),
  };

  // ---------- Paso 1: tipos de boleto ----------
  Widget _pasoBoletos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '¿Cuántos boletos quieres?',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'El precio depende del tipo de boleto · máximo ${CompraService.maximoBoletos} por compra',
          style: const TextStyle(color: AppTheme.textoSuave),
        ),
        const SizedBox(height: 16),
        for (final t in _tipos)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(_iconoTipo(t.id), color: AppTheme.rojo),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.nombre,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          pesos(t.precio),
                          style: const TextStyle(color: AppTheme.textoSuave),
                        ),
                      ],
                    ),
                  ),
                  _Contador(
                    valor: _cantidades[t.id] ?? 0,
                    onMenos: () => _cambiarCantidad(t, -1),
                    onMas: _totalBoletos >= CompraService.maximoBoletos
                        ? null
                        : () => _cambiarCantidad(t, 1),
                  ),
                ],
              ),
            ),
          ),
        if (_tipos.any((t) => t.id == 'estudiante' || t.id == 'adulto_mayor'))
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Estudiantes y adultos mayores deben mostrar su credencial en taquilla.',
              style: TextStyle(color: AppTheme.textoSuave, fontSize: 12),
            ),
          ),
      ],
    );
  }

  static IconData _iconoTipo(String id) => switch (id) {
    'nino' => Icons.child_care,
    'estudiante' => Icons.school_outlined,
    'adulto_mayor' => Icons.elderly,
    _ => Icons.person_outline,
  };

  // ---------- Paso 2: asientos ----------
  Widget _pasoAsientos() {
    final faltan = _totalBoletos - _elegidos.length;
    final elegidos = _elegidos.toList()..sort(_ordenAsiento);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Elige tus asientos',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          faltan > 0
              ? 'Te ${faltan == 1 ? 'falta' : 'faltan'} $faltan de $_totalBoletos'
              : '¡Listo! ${elegidos.join(', ')}',
          style: TextStyle(
            color: faltan > 0 ? AppTheme.textoSuave : Colors.greenAccent,
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 20),
            child: MapaAsientos(
              sala: _sala!,
              ocupados: _ocupados,
              elegidos: _elegidos,
              onTocar: _tocarAsiento,
            ),
          ),
        ),
      ],
    );
  }

  // ---------- Paso 3: pago simulado ----------
  Widget _pasoPago() {
    final asientos = _elegidos.toList()..sort(_ordenAsiento);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Confirma tu compra',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Asientos',
                  style: TextStyle(color: AppTheme.textoSuave, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final a in asientos)
                      Chip(
                        label: Text(a),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                const Divider(height: 28),
                _desglose(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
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
                  'Pago simulado: no se pide ninguna tarjeta y no se hace ningún cobro real.',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _desglose() {
    final lineas = [
      for (final t in _tipos)
        if ((_cantidades[t.id] ?? 0) > 0) (t, _cantidades[t.id]!),
    ];
    return Column(
      children: [
        if (lineas.isEmpty)
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Aún no eliges boletos',
              style: TextStyle(color: AppTheme.textoSuave),
            ),
          ),
        for (final (t, n) in lineas)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(child: Text('$n × ${t.nombre}')),
                Text(pesos(t.precio * n)),
              ],
            ),
          ),
        if (lineas.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                pesos(_total),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  String get _textoBoton => switch (_paso) {
    0 => 'Elegir asientos',
    1 => 'Continuar',
    _ => 'Pagar ${pesos(_total)} (simulado)',
  };

  Widget _botonPrincipal() {
    return FilledButton(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: _puedeAvanzar ? _siguiente : null,
      child: _pagando
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(
              _textoBoton,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
    );
  }

  Widget _barraInferior() {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.superficie,
        border: Border(top: BorderSide(color: Color(0xFF2A2A33))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_totalBoletos ${_totalBoletos == 1 ? 'boleto' : 'boletos'}',
                    style: const TextStyle(
                      color: AppTheme.textoSuave,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    pesos(_total),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(child: _botonPrincipal()),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botones − número +
class _Contador extends StatelessWidget {
  const _Contador({
    required this.valor,
    required this.onMenos,
    required this.onMas,
  });
  final int valor;
  final VoidCallback onMenos;
  final VoidCallback? onMas;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          onPressed: valor > 0 ? onMenos : null,
          icon: const Icon(Icons.remove, size: 18),
          visualDensity: VisualDensity.compact,
        ),
        SizedBox(
          width: 34,
          child: Text(
            '$valor',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton.filled(
          onPressed: onMas,
          icon: const Icon(Icons.add, size: 18),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

// ---------- Formatos compartidos ----------
const _meses = [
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
const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

/// "Vie 14 nov"
String fechaLarga(DateTime f) =>
    '${_dias[f.weekday - 1]} ${f.day} ${_meses[f.month - 1]}';

/// "$1,250.00"
String pesos(double v) {
  final partes = v.toStringAsFixed(2).split('.');
  final entero = partes[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '\$$entero.${partes[1]}';
}
