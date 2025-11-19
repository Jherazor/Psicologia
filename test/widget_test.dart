// test/widget_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:psicologia/main.dart';

void main() {
  testWidgets('Carga Home y navega a Citas y Perfil', (tester) async {
    await tester.pumpWidget(const PsicologiaApp());
    await tester.pumpAndSettle();

    // Home (título del SliverAppBar)
    expect(find.text('Citas Psicología'), findsOneWidget);

    // Ir a "Citas"
    await tester.tap(find.text('Citas'));
    await tester.pumpAndSettle();
    expect(find.text('Mis Citas'), findsOneWidget);

    // Ir a "Perfil"
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil'), findsWidgets);
  });
}
