import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/art/level_style.dart';
import 'package:galdi/features/structures/domain/structure.dart';

void main() {
  test('lee grupos, estructura, ejemplos y aviso', () {
    final groups = parseStructures('''
# Presente
## Verbo «be»
= sujeto + am / is / are
Significa «ser»
y «estar».
- I'm tired. | Estoy cansado.
- She is here. | Está aquí.
! No omitas el sujeto.
## Otra
= x
Y.
- a | b
- c | d
''');
    expect(groups.single.title, 'Presente');
    final s = groups.single.structures.first;
    expect(s.title, 'Verbo «be»');
    expect(s.pattern, 'sujeto + am / is / are');
    expect(s.explanation, 'Significa «ser» y «estar».');
    expect(s.examples.map((e) => e.spanish), ['Estoy cansado.', 'Está aquí.']);
    expect(s.warning, 'No omitas el sujeto.');
    expect(groups.single.structures.last.warning, isNull);
  });

  test('rechaza lo incompleto', () {
    void bad(String text) =>
        expect(() => parseStructures(text), throwsFormatException);
    bad('# G\n## T\n= p\nTexto.\n- uno | uno'); // un solo ejemplo
    bad('# G\n## T\nTexto.\n- a | a\n- b | b'); // sin fórmula
    bad('# G\n## T\n= p\nTexto.\n- a | a\n- sin traducción');
    bad('## T\n= p\nTexto.\n- a | a\n- b | b'); // sin grupo
  });

  for (final cefr in cefrLevels) {
    test('contenido de $cefr: completo y sin títulos repetidos', () {
      final groups = parseStructures(
        File('assets/structures/${cefr.toLowerCase()}.txt').readAsStringSync(),
      );
      final titles = [
        for (final g in groups)
          for (final s in g.structures) s.title,
      ];
      expect(titles.length, greaterThanOrEqualTo(20));
      expect(titles.toSet().length, titles.length);
      expect(groups.every((g) => g.structures.isNotEmpty), isTrue);
    });
  }
}
