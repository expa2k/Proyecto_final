import 'package:flutter/material.dart';

import '../models/cine.dart';
import '../models/funcion.dart';
import '../models/pelicula.dart';
import '../services/cartelera_service.dart';
import '../theme/app_theme.dart';
import '../widgets/diseno_detalle.dart';
import '../widgets/info_pelicula.dart';
import '../widgets/poster.dart';
import '../widgets/trailer.dart';

/// Detalle de una película: tráiler, nombre en inglés, sinopsis y
/// horarios en los cines cercanos. (La compra llega en la fase 5.)
class PeliculaScreen extends StatefulWidget {
  const PeliculaScreen({
    super.key,
    required this.pelicula,
    required this.cines,
  });

  final Pelicula pelicula;

  /// Cines cercanos, ya ordenados por distancia.
  final List<Cine> cines;

  @override
  State<PeliculaScreen> createState() => _PeliculaScreenState();
}

class _PeliculaScreenState extends State<PeliculaScreen> {
  final _cartelera = CarteleraService();

  bool _cargando = true;
  String? _error;
  List<Funcion> _funciones = [];
  List<DateTime> _dias = [];
  DateTime? _diaSeleccionado;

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
      final funciones = await _cartelera.funcionesDePelicula(
        widget.pelicula.id,
        widget.cines,
      );
      final dias = funciones.map((f) => f.dia).toSet().toList()..sort();
      if (!mounted) return;
      setState(() {
        _funciones = funciones;
        _dias = dias;
        _diaSeleccionado = dias.isEmpty ? null : dias.first;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar los horarios.';
        _cargando = false;
      });
    }
  }

  void _elegirFuncion(Funcion f, Cine cine) {
    // La compra de boletos se agrega en la fase 5.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${cine.nombre} · ${_nombreDia(f.dia)} ${f.horaTexto} · Sala ${f.sala}',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pelicula;
    return Scaffold(
      appBar: AppBar(
        title: Text(p.titulo, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Actualizar horarios',
            onPressed: _cargando ? null : _cargar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: DisenoDetalle(
        // Izquierda (o arriba en celular): tráiler, datos y sinopsis
        principal: (dosColumnas) => [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Trailer(url: p.trailerUrl),
          ),
          _encabezado(p, posterGrande: dosColumnas),
          const SizedBox(height: 20),
          InfoPelicula(
            titulo: p.titulo,
            tituloOriginal: p.tituloOriginal,
            sinopsis: p.sinopsis,
            director: p.director,
            actores: p.actores,
          ),
        ],
        // Derecha (o abajo en celular): horarios
        lateral: (dosColumnas) => [
          TituloSeccion('Horarios', icono: dosColumnas ? Icons.schedule : null),
          ..._horarios(),
        ],
      ),
    );
  }

  Widget _encabezado(Pelicula p, {bool posterGrande = false}) {
    final texto = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: posterGrande ? 150 : 120,
            child: Poster(url: p.posterUrl),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.titulo,
                  style: texto.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final d in [
                      p.duracion,
                      p.clasificacion,
                      p.genero,
                    ].whereType<String>())
                      Chip(
                        label: Text(d),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _horarios() {
    if (_cargando) {
      return const [
        Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_error != null) {
      return [
        MensajeCentro(
          icono: Icons.wifi_off,
          texto: _error!,
          accion: 'Reintentar',
          onAccion: _cargar,
        ),
      ];
    }
    if (_funciones.isEmpty) {
      return const [
        MensajeCentro(
          icono: Icons.event_busy,
          texto: 'No hay más funciones de esta película en los cines cercanos.',
        ),
      ];
    }

    final delDia = _funciones.where((f) => f.dia == _diaSeleccionado).toList();
    return [
      _selectorDias(),
      const SizedBox(height: 8),
      // Un bloque por cine, en orden de cercanía
      for (final cine in widget.cines)
        if (delDia.any((f) => f.cineId == cine.id))
          _TarjetaCine(
            cine: cine,
            funciones: delDia.where((f) => f.cineId == cine.id).toList(),
            onElegir: (f) => _elegirFuncion(f, cine),
          ),
    ];
  }

  Widget _selectorDias() {
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _dias.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final dia = _dias[i];
          final elegido = dia == _diaSeleccionado;
          return ChoiceChip(
            selected: elegido,
            showCheckmark: false,
            selectedColor: AppTheme.rojo,
            labelPadding: const EdgeInsets.symmetric(
              horizontal: 6,
              vertical: 2,
            ),
            label: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _nombreDia(dia),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${dia.day} ${_meses[dia.month - 1]}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            onSelected: (_) => setState(() => _diaSeleccionado = dia),
          );
        },
      ),
    );
  }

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
  static const _diasSemana = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  static String _nombreDia(DateTime dia) {
    final hoy = DateTime.now();
    final hoySinHora = DateTime(hoy.year, hoy.month, hoy.day);
    final diferencia = dia.difference(hoySinHora).inDays;
    if (diferencia == 0) return 'Hoy';
    if (diferencia == 1) return 'Mañana';
    return _diasSemana[dia.weekday - 1];
  }
}

/// Bloque con el nombre del cine y sus horarios agrupados por versión/formato.
class _TarjetaCine extends StatelessWidget {
  const _TarjetaCine({
    required this.cine,
    required this.funciones,
    required this.onElegir,
  });

  final Cine cine;
  final List<Funcion> funciones;
  final ValueChanged<Funcion> onElegir;

  @override
  Widget build(BuildContext context) {
    // Agrupar: "Español · Confort" -> [funciones]
    final grupos = <String, List<Funcion>>{};
    for (final f in funciones) {
      grupos.putIfAbsent(f.tipo.isEmpty ? 'General' : f.tipo, () => []).add(f);
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  cine.platino ? Icons.star : Icons.theaters,
                  color: AppTheme.rojo,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cine.nombre,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  cine.distanciaTexto,
                  style: const TextStyle(color: AppTheme.textoSuave),
                ),
              ],
            ),
            for (final g in grupos.entries) ...[
              const SizedBox(height: 14),
              Text(
                g.key,
                style: const TextStyle(
                  color: AppTheme.textoSuave,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in g.value)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: AppTheme.rojo),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      onPressed: () => onElegir(f),
                      child: Text(f.horaTexto),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
