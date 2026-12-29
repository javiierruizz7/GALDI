import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/flashcards/domain/word_register.dart';
import 'package:galdi/features/session/domain/session_card.dart';

void main() {
  Map<String, dynamic> row(Map<String, dynamic> extra) => {
    'concept_id': 1,
    'prompt': 'hasta que',
    'accepted': ['until', 'till'],
    'cefr': 'A2',
    'kind': 'new',
    ...extra,
  };

  test('lee el registro de cada respuesta', () {
    final card = SessionCard.fromRow(
      row({
        'registers': ['neutral', 'informal'],
      }),
    );
    expect(card.registers, [WordRegister.neutral, WordRegister.informal]);
    expect(card.register, WordRegister.neutral);
  });

  test('sin registro, con un valor desconocido o con el servidor antiguo', () {
    expect(SessionCard.fromRow(row({})).register, isNull);
    expect(SessionCard.fromRow(row({'registers': null})).register, isNull);
    final odd = SessionCard.fromRow(
      row({
        'registers': ['slang', null],
      }),
    );
    expect(odd.register, isNull);
  });
}
