/// Corrección de respuestas: normaliza lo que escribe o dice el usuario y lo
/// compara con las respuestas aceptadas de la tarjeta.
library;

/// Resultado de comparar una respuesta.
enum MatchKind {
  /// Coincide con una respuesta aceptada.
  exact,

  /// A una letra de una respuesta aceptada de 5 o más letras.
  typo,

  /// No coincide.
  none,
}

class MatchResult {
  const new(this.kind, [this.matched]);

  final MatchKind kind;

  /// Texto original de la respuesta aceptada que ha coincidido.
  final String? matched;
}

const _diacritics = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ā': 'a',
  'ç': 'c',
  'č': 'c',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ī': 'i',
  'ñ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ō': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ū': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'š': 's',
  'ž': 'z',
  'ß': 'ss',
  'æ': 'ae',
  'œ': 'oe',
};

final _apostrophes = RegExp("['’‘`´]");
final _dashes = RegExp('[-‐‑–—_/]');
final _punctuation = RegExp(r'[^\p{L}\p{N}\s]', unicode: true);
final _spaces = RegExp(r'\s+');
final _leadingWord = RegExp('^(a|an|the|to) (?=.)');

/// Normaliza una respuesta para compararla.
String normalizeAnswer(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_diacritics[char] ?? char);
  }
  return buffer
      .toString()
      .replaceAll(_apostrophes, '')
      .replaceAll(_dashes, ' ')
      .replaceAll(_punctuation, '')
      .replaceAll(_spaces, ' ')
      .trim()
      .replaceFirst(_leadingWord, '');
}

/// Compara una respuesta escrita: exacta, con una errata o nada.
MatchResult matchTyped(String input, List<String> accepted) {
  final answer = normalizeAnswer(input);
  if (answer.isEmpty) return const MatchResult(MatchKind.none);

  for (final option in accepted) {
    if (normalizeAnswer(option) == answer) {
      return MatchResult(MatchKind.exact, option);
    }
  }
  for (final option in accepted) {
    final target = normalizeAnswer(option);
    if (target.length >= 5 && _levenshtein(answer, target) == 1) {
      return MatchResult(MatchKind.typo, option);
    }
  }
  return const MatchResult(MatchKind.none);
}

/// Compara las alternativas del reconocedor de voz: solo coincidencia exacta.
MatchResult matchSpoken(List<String> alternatives, List<String> accepted) {
  final heard = {
    for (final alternative in alternatives) normalizeAnswer(alternative),
  }..remove('');
  for (final option in accepted) {
    if (heard.contains(normalizeAnswer(option))) {
      return MatchResult(MatchKind.exact, option);
    }
  }
  return const MatchResult(MatchKind.none);
}

int _levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;

  var previous = List<int>.generate(b.length + 1, (i) => i);
  var current = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    current[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      current[j] = [
        previous[j] + 1,
        current[j - 1] + 1,
        previous[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
    final swap = previous;
    previous = current;
    current = swap;
  }
  return previous[b.length];
}
