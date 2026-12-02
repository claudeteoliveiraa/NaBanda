import 'package:flutter_test/flutter_test.dart';
import 'package:nabanda/main.dart';

void main() {
  testWidgets('A aplicação NaBanda apresenta a navegação principal', (tester) async {
    await tester.pumpWidget(const NaBandaApp());
    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Moradas'), findsOneWidget);
    expect(find.text('Mapa'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
  });
}
