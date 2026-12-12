import 'package:cartelera_cinemex/models/sala.dart';
import 'package:cartelera_cinemex/widgets/mapa_asientos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _compacta = Sala(filas: 8, asientosPorFila: 10, pasillos: {5});

Future<List<String>> _montar(
  WidgetTester tester,
  Sala sala, {
  Set<String> ocupados = const {},
  double ancho = 1200,
}) async {
  final tocados = <String>[];
  tester.view.physicalSize = Size(ancho, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MapaAsientos(
            sala: sala,
            ocupados: ocupados,
            elegidos: const {},
            onTocar: tocados.add,
          ),
        ),
      ),
    ),
  );
  return tocados;
}

int _contarAsientos(WidgetTester tester) =>
    tester.widgetList<Tooltip>(find.byType(Tooltip)).length;

void main() {
  test('Sala.fromMap lee el JSON de sala_funcion', () {
    final grande = Sala.fromMap({
      'filas': 12,
      'asientos_por_fila': 18,
      'pasillos': [4, 14],
    });
    expect(grande.letras.first, 'A');
    expect(grande.letras.last, 'L');
    expect(grande.pasillos, {4, 14});
    expect(grande.asientos.length, 216);
    expect(grande.asientos, contains('L18'));
  });

  testWidgets('dibuja la Compacta: 80 asientos, de A1 a H10', (tester) async {
    await _montar(tester, _compacta);
    expect(_contarAsientos(tester), 80);
    expect(find.byTooltip('A1'), findsOneWidget);
    expect(find.byTooltip('H10'), findsOneWidget);
    expect(find.byTooltip('I1'), findsNothing);
    expect(find.byTooltip('A11'), findsNothing);
  });

  testWidgets('dibuja la Clásica: 140 asientos', (tester) async {
    await _montar(tester, Sala.clasica);
    expect(_contarAsientos(tester), 140);
    expect(find.byTooltip('J14'), findsOneWidget);
  });

  testWidgets('no muestra el nombre del diseño', (tester) async {
    await _montar(tester, _compacta);
    for (final nombre in ['Clásica', 'Compacta', 'Grande', 'Platino']) {
      expect(find.textContaining(nombre), findsNothing);
    }
  });

  testWidgets('tocar un asiento libre avisa; uno ocupado no', (tester) async {
    final tocados = await _montar(tester, _compacta, ocupados: {'B2'});
    await tester.tap(find.byTooltip('A1'));
    await tester.tap(find.byTooltip('B2 · ocupado'));
    expect(tocados, ['A1']);
  });

  testWidgets('el aviso de pellizcar depende del ancho de la sala', (
    tester,
  ) async {
    const grande = Sala(filas: 12, asientosPorFila: 18, pasillos: {4, 14});
    const aviso = 'Pellizca la sala para acercarla';

    // 700 px: la Compacta cabe completa, la Grande no.
    await _montar(tester, _compacta, ancho: 700);
    expect(find.text(aviso), findsNothing);
    await _montar(tester, grande, ancho: 700);
    expect(find.text(aviso), findsOneWidget);
  });
}
