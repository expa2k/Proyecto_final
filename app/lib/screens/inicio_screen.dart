import 'package:flutter/material.dart';

import '../models/cine.dart';
import '../models/estreno.dart';
import '../models/pelicula.dart';
import '../services/cartelera_service.dart';
import '../services/ubicacion_service.dart';
import '../theme/app_theme.dart';
import '../widgets/poster.dart';
import 'estreno_screen.dart';
import 'mis_avisos_screen.dart';
import 'mis_boletos_screen.dart';
import '../services/favoritos_service.dart';
import '../services/sesion_service.dart';
import 'pelicula_screen.dart';

/// Pantalla principal: cartelera de los cines cercanos + próximos estrenos.
class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  final _ubicacionService = UbicacionService();
  final _cartelera = CarteleraService();

  bool _cargando = true;
  String? _error;
  Ubicacion? _ubicacion;
  List<Cine> _cines = [];
  List<Pelicula> _peliculas = [];
  List<Estreno> _estrenos = [];

  @override
  void initState() {
    super.initState();
    FavoritosService.instancia.addListener(_alCambiarFavoritos);
    _cargar();
  }

  @override
  void dispose() {
    FavoritosService.instancia.removeListener(_alCambiarFavoritos);
    super.dispose();
  }

  void _alCambiarFavoritos() {
    if (mounted) setState(() {});
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final ubicacion = await _ubicacionService.obtener();
      final cines = await _cartelera.cinesCercanos(ubicacion);
      final resultados = await Future.wait([
        _cartelera.peliculasEnCines(cines),
        _cartelera.proximosEstrenos(),
      ]);
      if (!mounted) return;
      setState(() {
        _ubicacion = ubicacion;
        _cines = cines;
        _peliculas = resultados[0] as List<Pelicula>;
        _estrenos = resultados[1] as List<Estreno>;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error =
            'No se pudo cargar la cartelera.\nRevisa tu conexión a internet.';
        _cargando = false;
      });
    }
  }

  /// Pide confirmación y cierra la sesión. `PuertaSesion` muestra el login.
  Future<void> _confirmarCerrarSesion() async {
    final correo = SesionService.correo;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: Text(
          [
            if (correo != null) 'Cuenta: $correo',
            'Dejarás de recibir los avisos de esta cuenta en este celular.',
          ].join('\n\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (ok == true) await SesionService.cerrarSesion();
  }

  void _verCines() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.superficie,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Cines cerca de ti',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            for (final c in _cines)
              ListTile(
                leading: Icon(
                  c.platino ? Icons.star : Icons.theaters,
                  color: AppTheme.rojo,
                ),
                title: Text(c.nombre),
                subtitle: Text(
                  c.direccion ?? c.zona ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  c.distanciaTexto,
                  style: const TextStyle(color: AppTheme.textoSuave),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            children: [
              Icon(Icons.local_movies, color: AppTheme.rojo),
              SizedBox(width: 8),
              // Con 4 íconos a la derecha puede no caber: se recorta con "…"
              Flexible(
                child: Text(
                  'Cartelera Cinemex',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Mis avisos',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MisAvisosScreen()),
              ),
              icon: const Icon(Icons.notifications_outlined),
            ),
            IconButton(
              tooltip: 'Mis boletos',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MisBoletosScreen()),
              ),
              icon: const Icon(Icons.confirmation_number_outlined),
            ),
            IconButton(
              tooltip: 'Actualizar',
              onPressed: _cargando ? null : _cargar,
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: _confirmarCerrarSesion,
              icon: const Icon(Icons.logout),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(96),
            child: Column(
              children: [
                _barraUbicacion(),
                const TabBar(
                  tabs: [
                    Tab(text: 'En cartelera'),
                    Tab(text: 'Próximamente'),
                  ],
                ),
              ],
            ),
          ),
        ),
        body: _cuerpo(),
      ),
    );
  }

  Widget _barraUbicacion() {
    if (_cargando || _ubicacion == null) {
      return const SizedBox(
        height: 48,
        child: Center(
          child: Text(
            'Buscando cines cercanos…',
            style: TextStyle(color: AppTheme.textoSuave),
          ),
        ),
      );
    }
    final u = _ubicacion!;
    final texto = _cines.length == 1
        ? 'Cine más cercano: ${_cines.first.nombre}'
        : '${_cines.length} cines cerca de ti · el más cercano a ${_cines.first.distanciaTexto}';
    return SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: ActionChip(
                avatar: const Icon(Icons.place, size: 18, color: AppTheme.rojo),
                label: Text(texto, overflow: TextOverflow.ellipsis),
                onPressed: _verCines,
              ),
            ),
            if (u.aproximada)
              Tooltip(
                message:
                    '${u.motivo}. Se usa ${UbicacionService.ciudadPorDefecto} como ubicación.',
                child: IconButton(
                  icon: const Icon(
                    Icons.location_disabled,
                    color: Colors.amber,
                  ),
                  onPressed: _cargar,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _cuerpo() {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return MensajeCentro(
        icono: Icons.wifi_off,
        texto: _error!,
        accion: 'Reintentar',
        onAccion: _cargar,
      );
    }
    return AnchoMaximo(
      ancho: 1440,
      child: TabBarView(children: [_tabCartelera(), _tabEstrenos()]),
    );
  }

  Widget _tabCartelera() {
    if (_peliculas.isEmpty) {
      return MensajeCentro(
        icono: Icons.event_busy,
        texto: 'Por ahora no hay funciones en los cines cercanos a ti.',
        accion: 'Actualizar',
        onAccion: _cargar,
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: CuadriculaPeliculas(
        cantidad: _peliculas.length,
        constructor: (context, i) {
          final p = _peliculas[i];
          return TarjetaPelicula(
            titulo: p.titulo,
            posterUrl: p.posterUrl,
            subtitulo: [
              p.duracion,
              p.clasificacion,
            ].whereType<String>().join(' · '),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PeliculaScreen(pelicula: p, cines: _cines),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tabEstrenos() {
    if (_estrenos.isEmpty) {
      return const MensajeCentro(
        icono: Icons.upcoming,
        texto: 'No hay próximos estrenos anunciados.',
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: CuadriculaPeliculas(
        cantidad: _estrenos.length,
        constructor: (context, i) {
          final e = _estrenos[i];
          return TarjetaPelicula(
            titulo: e.titulo,
            posterUrl: e.posterUrl,
            subtitulo: e.genero,
            etiqueta: _fechaCorta(e.fechaEstreno),
            marcado: FavoritosService.instancia.esFavorito(e.id),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => EstrenoScreen(estreno: e)),
            ),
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
  static String _fechaCorta(DateTime f) => '${f.day} ${_meses[f.month - 1]}';
}
