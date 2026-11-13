import 'package:flutter/material.dart';

import '../models/compra.dart';
import '../services/compra_service.dart';
import '../theme/app_theme.dart';
import '../widgets/poster.dart';
import 'boleto_screen.dart';
import 'compra_screen.dart' show fechaLarga, pesos;

/// Historial de compras del usuario (de este dispositivo).
class MisBoletosScreen extends StatefulWidget {
  const MisBoletosScreen({super.key});

  @override
  State<MisBoletosScreen> createState() => _MisBoletosScreenState();
}

class _MisBoletosScreenState extends State<MisBoletosScreen> {
  final _servicio = CompraService();
  late Future<List<Compra>> _compras = _servicio.misCompras();

  Future<void> _recargar() async {
    setState(() => _compras = _servicio.misCompras());
    await _compras;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis boletos')),
      body: FutureBuilder<List<Compra>>(
        future: _compras,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return MensajeCentro(
              icono: Icons.wifi_off,
              texto: 'No se pudieron cargar tus boletos.',
              accion: 'Reintentar',
              onAccion: _recargar,
            );
          }
          final compras = snap.data!;
          if (compras.isEmpty) {
            return const MensajeCentro(
              icono: Icons.confirmation_number_outlined,
              texto: 'Aún no has comprado boletos.\nElige una película y un horario para empezar.',
            );
          }
          return RefreshIndicator(
            onRefresh: _recargar,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: compras.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) =>
                      _TarjetaCompra(compra: compras[i]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TarjetaCompra extends StatelessWidget {
  const _TarjetaCompra({required this.compra});
  final Compra compra;

  @override
  Widget build(BuildContext context) {
    final c = compra;
    final pasada = c.inicio != null && c.inicio!.isBefore(DateTime.now());
    return Opacity(
      opacity: pasada ? 0.55 : 1,
      child: Card(
        child: InkWell(
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => BoletoScreen(compra: c))),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                SizedBox(width: 56, child: Poster(url: c.posterUrl, radio: 6)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.pelicula ?? 'Película',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        c.cine ?? '',
                        style: const TextStyle(
                          color: AppTheme.textoSuave,
                          fontSize: 13,
                        ),
                      ),
                      if (c.inicio != null)
                        Text(
                          '${fechaLarga(c.inicio!)} · Sala ${c.sala ?? '-'}${pasada ? ' · ya pasó' : ''}',
                          style: const TextStyle(
                            color: AppTheme.textoSuave,
                            fontSize: 13,
                          ),
                        ),
                      Text(
                        'Asientos: ${c.asientos.join(', ')}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      pesos(c.total),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${c.cantidad} ${c.cantidad == 1 ? 'boleto' : 'boletos'}',
                      style: const TextStyle(
                        color: AppTheme.textoSuave,
                        fontSize: 12,
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppTheme.textoSuave),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
