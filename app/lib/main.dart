import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'screens/boleto_screen.dart';
import 'screens/estreno_screen.dart';
import 'screens/inicio_screen.dart';
import 'screens/mis_avisos_screen.dart';
import 'services/cartelera_service.dart';
import 'services/compra_service.dart';
import 'services/notificaciones_service.dart';
import 'services/recordatorios.dart';
import 'services/segundo_plano/segundo_plano.dart';
import 'services/sesion_service.dart';
import 'theme/app_theme.dart';

/// Para abrir pantallas desde una notificación.
final navegador = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  await NotificacionesService.inicializar();
  runApp(const CarteleraApp());

  // Tareas de arranque que no bloquean la pantalla:
  // sesión anónima -> favoritos y recordatorios -> revisión diaria.
  unawaited(
    SesionService.asegurar()
        .then((_) => sincronizarRecordatorios())
        .catchError((_) {}),
  );
  unawaited(registrarRevisionDiaria().catchError((_) {}));
}

class CarteleraApp extends StatefulWidget {
  const CarteleraApp({super.key});

  @override
  State<CarteleraApp> createState() => _CarteleraAppState();
}

class _CarteleraAppState extends State<CarteleraApp> {
  StreamSubscription<String>? _toques;

  @override
  void initState() {
    super.initState();
    _toques = NotificacionesService.toques.listen(_abrirDesdeNotificacion);
    final inicial = NotificacionesService.payloadInicial;
    if (inicial != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _abrirDesdeNotificacion(inicial),
      );
    }
  }

  @override
  void dispose() {
    _toques?.cancel();
    super.dispose();
  }

  /// `estreno:4650` abre el detalle del estreno; `compra:<uuid>` abre el boleto con QR.
  Future<void> _abrirDesdeNotificacion(String payload) async {
    final nav = navegador.currentState;
    if (nav == null) return;
    try {
      if (payload.startsWith('estreno:')) {
        final id = int.parse(payload.substring('estreno:'.length));
        final lista = await CarteleraService().estrenosPorIds([id]);
        if (lista.isNotEmpty) {
          nav.push(
            MaterialPageRoute(
              builder: (_) => EstrenoScreen(estreno: lista.first),
            ),
          );
        }
      } else if (payload.startsWith('compra:')) {
        await SesionService.asegurar();
        final compra = await CompraService().compraPorId(
          payload.substring('compra:'.length),
        );
        if (compra != null) {
          nav.push(
            MaterialPageRoute(builder: (_) => BoletoScreen(compra: compra)),
          );
        }
      } else if (payload == 'prueba') {
        nav.push(MaterialPageRoute(builder: (_) => const MisAvisosScreen()));
      }
    } catch (_) {
      // Sin internet: simplemente se queda en la pantalla principal
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cartelera Cinemex',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.oscuro,
      navigatorKey: navegador,
      home: const InicioScreen(),
    );
  }
}
