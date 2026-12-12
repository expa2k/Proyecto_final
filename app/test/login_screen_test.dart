import 'package:cartelera_cinemex/screens/login_screen.dart';
import 'package:cartelera_cinemex/services/sesion_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget hijo) => MaterialApp(home: hijo);

void main() {
  testWidgets('abre en modo Entrar', (tester) async {
    await tester.pumpWidget(_app(const LoginScreen()));
    expect(find.text('Entra para ver tus boletos y avisos'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);
  });

  testWidgets('valida antes de enviar y no llama al servicio', (tester) async {
    var llamadas = 0;
    await tester.pumpWidget(
      _app(LoginScreen(entrar: (_, _) async => llamadas++)),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pump();
    expect(find.text('Escribe un correo válido'), findsOneWidget);
    expect(find.text('Escribe tu contraseña'), findsOneWidget);
    expect(llamadas, 0);
  });

  testWidgets('crear cuenta exige 6 caracteres y conserva el correo', (
    tester,
  ) async {
    String? correoEnviado;
    await tester.pumpWidget(
      _app(LoginScreen(crearCuenta: (c, _) async => correoEnviado = c)),
    );
    await tester.enterText(find.byType(TextFormField).first, ' Jorge@Correo.com');
    await tester.tap(find.text('Crear cuenta').first);
    await tester.pump();
    expect(find.text(' Jorge@Correo.com'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).last, '12345');
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.pump();
    expect(
      find.text('La contraseña debe tener al menos 6 caracteres'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextFormField).last, '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.pump();
    expect(correoEnviado, 'jorge@correo.com');
  });

  testWidgets('muestra el error del servidor', (tester) async {
    await tester.pumpWidget(
      _app(
        LoginScreen(
          entrar: (_, _) async =>
              throw SesionException('Correo o contraseña incorrectos.'),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, 'a@b.com');
    await tester.enterText(find.byType(TextFormField).last, 'mala');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });
}
