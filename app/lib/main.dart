import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';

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
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFD6001C)),
        useMaterial3: true,
      ),
      home: const InicioPage(),
    );
  }
}

/// Pantalla temporal de la fase 0: solo confirma que la app arranca
/// y que el cliente de Supabase quedó inicializado.
class InicioPage extends StatelessWidget {
  const InicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    final conectado = Supabase.instance.client.rest.url.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Cartelera Cinemex')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.local_movies, size: 72),
            const SizedBox(height: 16),
            Text(
              conectado ? 'Supabase inicializado ✔' : 'Sin conexión a Supabase',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
