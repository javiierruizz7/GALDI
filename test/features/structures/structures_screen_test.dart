import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/progress/data/progress_repository.dart';
import 'package:galdi/features/session/data/speaker.dart';
import 'package:galdi/features/structures/data/structures_repository.dart';
import 'package:galdi/features/structures/domain/structure.dart';
import 'package:galdi/features/structures/presentation/structures_screen.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeSpeaker speaker;

  Future<void> pump(WidgetTester tester) async {
    speaker = FakeSpeaker();
    await pumpRouted(
      tester,
      const StructuresScreen(),
      overrides: [
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        progressRepositoryProvider.overrideWithValue(
          FakeProgressRepository([level('A1', seen: 20), level('A2')]),
        ),
        speakerProvider.overrideWithValue(speaker),
        structuresProvider.overrideWith(
          (ref, cefr) => [
            StructureGroup('Grupo $cefr', [
              Structure(
                title: 'Estructura $cefr',
                pattern: 'sujeto + verbo',
                explanation: 'Se usa así.',
                examples: const [
                  StructureExample('I work.', 'Trabajo.'),
                  StructureExample('You work.', 'Trabajas.'),
                ],
                warning: 'Cuidado.',
              ),
            ]),
          ],
        ),
      ],
    );
  }

  testWidgets('abre en el nivel del usuario y se puede cambiar', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Grupo A2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('level-C1')));
    await tester.pumpAndSettle();
    expect(find.text('Grupo A2'), findsNothing);
    expect(find.text('Estructura C1'), findsOneWidget);
  });

  testWidgets('al tocar: explicación, ejemplos, aviso y audio', (tester) async {
    await pump(tester);
    expect(find.text('Se usa así.'), findsNothing);
    await tester.tap(find.text('Estructura A2'));
    await tester.pumpAndSettle();
    expect(find.text('Se usa así.'), findsOneWidget);
    expect(find.text('I work.'), findsOneWidget);
    expect(find.text('Trabajas.'), findsOneWidget);
    expect(find.text('Cuidado.'), findsOneWidget);
    await tester.tap(find.byTooltip('Escuchar').first);
    expect(speaker.spoken, ['I work.']);
  });
}
