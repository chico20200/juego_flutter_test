import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';

import 'package:flutter_gravity_ball/main.dart';

Future<void> openGame(WidgetTester tester) async {
  await tester.pumpWidget(const GravityApp());
  expect(find.text('Cargando...'), findsOneWidget);
  // El juego usa un Ticker continuo, así que se avanza un tiempo fijo
  // en lugar de usar pumpAndSettle.
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(seconds: 1));
  await tester.tap(find.text('Jugar'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('pasa de la pantalla de carga al menú y al juego',
      (WidgetTester tester) async {
    await openGame(tester);
    expect(find.text('Nivel 1'), findsOneWidget);
    expect(find.text('Jugar / continuar'), findsOneWidget);
    expect(find.textContaining('Z: 0.0 m/s²'), findsOneWidget);
  });

  testWidgets('keeps the active game when the app loses focus',
      (WidgetTester tester) async {
    await openGame(tester);
    await tester.tap(find.text('Jugar / continuar'));
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('Jugar / continuar'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Jugar / continuar'), findsNothing);
  });
}
