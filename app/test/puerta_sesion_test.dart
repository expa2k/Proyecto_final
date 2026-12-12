import 'dart:async';

import 'package:cartelera_cinemex/screens/puerta_sesion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late StreamController<AuthState> cambios;
  late bool conSesion;
  late int entradas;
  late int salidas;

  setUp(() {
    cambios = StreamController<AuthState>.broadcast();
    conSesion = false;
    entradas = 0;
    salidas = 0;
  });
  tearDown(() => cambios.close());

  Widget puerta() => MaterialApp(
    home: PuertaSesion(
      cambios: cambios.stream,
      haySesion: () => conSesion,
      alEntrar: () async => entradas++,
      alSalir: () async => salidas++,
      inicio: const Text('CARTELERA'),
      login: const Text('LOGIN'),
    ),
  );

  testWidgets('sin sesión muestra el login', (tester) async {
    await tester.pumpWidget(puerta());
    expect(find.text('LOGIN'), findsOneWidget);
    expect(entradas, 0);
  });

  testWidgets('con sesión guardada abre la cartelera y sincroniza', (
    tester,
  ) async {
    conSesion = true;
    await tester.pumpWidget(puerta());
    expect(find.text('CARTELERA'), findsOneWidget);
    expect(entradas, 1);
  });

  testWidgets('cambia al entrar y al cerrar sesión', (tester) async {
    await tester.pumpWidget(puerta());

    conSesion = true;
    cambios.add(const AuthState(AuthChangeEvent.signedIn, null));
    await tester.pump();
    expect(find.text('CARTELERA'), findsOneWidget);
    expect(entradas, 1);

    conSesion = false;
    cambios.add(const AuthState(AuthChangeEvent.signedOut, null));
    await tester.pump();
    await tester.pump();
    expect(find.text('LOGIN'), findsOneWidget);
    expect(salidas, 1);
  });
}
