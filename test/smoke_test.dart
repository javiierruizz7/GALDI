import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/main.dart';

void main() {
  testWidgets('arranca y muestra GALDI', (tester) async {
    await tester.pumpWidget(const GaldiApp());

    expect(find.text('GALDI'), findsOneWidget);
  });
}
