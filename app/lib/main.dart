import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'screens/inicio_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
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
