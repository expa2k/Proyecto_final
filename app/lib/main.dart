import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'screens/inicio_screen.dart';
import 'services/sesion_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  // Sesión anónima para compras y favoritos. No bloquea el arranque:
  // si falla (sin internet), se vuelve a intentar al comprar.
  SesionService.asegurar().catchError((_) {});
  runApp(const CarteleraApp());
}

class CarteleraApp extends StatelessWidget {
  const CarteleraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cartelera Cinemex',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.oscuro,
      home: const InicioScreen(),
    );
  }
}
