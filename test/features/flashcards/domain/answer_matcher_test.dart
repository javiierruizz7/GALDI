import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/flashcards/domain/answer_matcher.dart';

void main() {
  group('normalizeAnswer', () {
    test('minúsculas, sin espacios extra ni puntuación final', () {
      expect(normalizeAnswer('  The Dog. '), 'dog');
    });

    test('quita "to" inicial de los verbos', () {
      expect(normalizeAnswer('to run'), 'run');
    });

    test('quita un artículo inicial (a / an / the)', () {
      expect(normalizeAnswer('a cat'), 'cat');
      expect(normalizeAnswer('An apple'), 'apple');
    });

    test('no deja vacía una respuesta que solo es el artículo', () {
      expect(normalizeAnswer('the'), 'the');
      expect(normalizeAnswer('a'), 'a');
    });

    test('guiones como espacios y fuera el resto de puntuación', () {
      expect(normalizeAnswer('Ice-cream!'), 'ice cream');
      expect(normalizeAnswer('¿Hello?'), 'hello');
    });

    test('apóstrofos fuera', () {
      expect(normalizeAnswer("don't"), 'dont');
      expect(normalizeAnswer('don’t'), 'dont');
    });

    test('quita tildes y diacríticos', () {
      expect(normalizeAnswer('café'), 'cafe');
      expect(normalizeAnswer('Naïve'), 'naive');
    });

    test('colapsa espacios internos', () {
      expect(normalizeAnswer('ice    cream'), 'ice cream');
    });
  });

  group('matchTyped', () {
    test('coincide con cualquiera de las respuestas aceptadas', () {
      expect(matchTyped('car', ['car', 'automobile']).kind, MatchKind.exact);

      final result = matchTyped('automobile', ['car', 'automobile']);
      expect(result.kind, MatchKind.exact);
      expect(result.matched, 'automobile');
    });

    test('devuelve el texto aceptado original, no el normalizado', () {
      expect(matchTyped('ice cream', ['ice-cream']).matched, 'ice-cream');
    });

    test('variantes UK/US aceptadas si están en la lista', () {
      expect(matchTyped('colour', ['color', 'colour']).kind, MatchKind.exact);
    });

    test('puntuación, guiones, apóstrofos y tildes no impiden acertar', () {
      expect(matchTyped('Ice-cream!', ['ice cream']).kind, MatchKind.exact);
      expect(matchTyped('dont', ["don't"]).kind, MatchKind.exact);
      expect(matchTyped('café', ['cafe']).kind, MatchKind.exact);
      expect(matchTyped('The dog.', ['dog']).kind, MatchKind.exact);
    });

    test('una errata en palabra de 5 o más letras es typo', () {
      final result = matchTyped('hapy', ['happy']);
      expect(result.kind, MatchKind.typo);
      expect(result.matched, 'happy');
    });

    test('una errata en palabra corta no cuenta', () {
      expect(matchTyped('cat', ['car']).kind, MatchKind.none);
    });

    test('dos erratas no cuentan', () {
      expect(matchTyped('hapyy', ['happy']).kind, MatchKind.typo);
      expect(matchTyped('hepyy', ['happy']).kind, MatchKind.none);
    });

    test('exacto gana a typo cuando hay varias aceptadas', () {
      final result = matchTyped('house', ['horse', 'house']);
      expect(result.kind, MatchKind.exact);
      expect(result.matched, 'house');
    });

    test('respuesta vacía o solo espacios es none', () {
      expect(matchTyped('', ['dog']).kind, MatchKind.none);
      expect(matchTyped('   ', ['dog']).kind, MatchKind.none);
    });

    test('respuesta incorrecta es none sin matched', () {
      final result = matchTyped('table', ['dog']);
      expect(result.kind, MatchKind.none);
      expect(result.matched, isNull);
    });
  });

  group('artículo o "to" que forman parte de la respuesta', () {
    test('si la respuesta correcta lleva artículo, no se puede omitir', () {
      expect(matchTyped('little', ['a little']).kind, MatchKind.none);
      expect(matchTyped('few', ['a few']).kind, MatchKind.none);
    });

    test('escribirla completa sí acierta', () {
      expect(matchTyped('a little', ['a little']).kind, MatchKind.exact);
      expect(matchTyped('A little!', ['a little']).kind, MatchKind.exact);
    });

    test('añadir un artículo que la respuesta no lleva sigue valiendo', () {
      expect(matchTyped('the dog', ['dog']).kind, MatchKind.exact);
      expect(matchTyped('to run', ['run']).kind, MatchKind.exact);
    });

    test('por voz se aplica la misma regla', () {
      expect(matchSpoken(['little'], ['a little']).kind, MatchKind.none);
      expect(matchSpoken(['a little'], ['a little']).kind, MatchKind.exact);
    });
  });

  group('umbral de errata sin contar espacios', () {
    test('frase corta con espacio no admite errata', () {
      expect(matchTyped('go in', ['go on']).kind, MatchKind.none);
    });

    test('frase larga con una errata sí es typo', () {
      expect(matchTyped('a litle', ['a little']).kind, MatchKind.typo);
    });
  });

  group('matchSpoken', () {
    test('acierta si cualquier alternativa del reconocedor coincide', () {
      expect(
        matchSpoken(['the dogs', 'the dog'], ['dog']).kind,
        MatchKind.exact,
      );
    });

    test('nunca acepta erratas por voz', () {
      expect(matchSpoken(['dock'], ['dog']).kind, MatchKind.none);
      expect(matchSpoken(['hapy'], ['happy']).kind, MatchKind.none);
    });

    test('sin alternativas es none', () {
      expect(matchSpoken([], ['dog']).kind, MatchKind.none);
    });
  });
}
