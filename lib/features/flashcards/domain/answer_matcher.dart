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

/// Normaliza una respuesta para compararla, quitando además un artículo
/// (a / an / the) o "to" inicial.
String normalizeAnswer(String input) =>
    _clean(input).replaceFirst(_leadingWord, '');

/// Normalización sin quitar la palabra inicial.
String _clean(String input) {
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
      .trim();
}

final _leadingBe = RegExp('^be (?=.)');

const _irregularContractions = {
  "can't": 'can not',
  'cannot': 'can not',
  "won't": 'will not',
  "shan't": 'shall not',
  "let's": 'let us',
};

/// Contracciones regulares. «'s» solo se expande tras estas palabras: en las
/// demás suele ser posesivo.
final _contractions = [
  (RegExp(r"n't\b"), ' not'),
  (RegExp(r"'m\b"), ' am'),
  (RegExp(r"'re\b"), ' are'),
  (RegExp(r"'ve\b"), ' have'),
  (RegExp(r"'ll\b"), ' will'),
  (RegExp(r"(?<=\b(it|that|there|he|she|what|who|where|how|here))'s\b"), ' is'),
];
final _irregular = RegExp(r"\b(can't|cannot|won't|shan't|let's)\b");

String _expandContractions(String input) {
  var text = input
      .toLowerCase()
      .replaceAll(_apostrophes, "'")
      .replaceAllMapped(_irregular, (m) => _irregularContractions[m[0]]!);
  for (final (pattern, full) in _contractions) {
    text = text.replaceAll(pattern, full);
  }
  return text;
}

/// Formas aceptables de lo que dice o escribe el usuario: tal cual y sin
/// artículo/"to" inicial, con y sin contracciones. La respuesta correcta se
/// compara siempre completa, así "little" no vale por "a little", pero
/// "the dog" sí vale por "dog".
Set<String> _answerForms(String input) => {
  for (final text in [input, _expandContractions(input)]) ...[
    _clean(text),
    normalizeAnswer(text),
  ],
}..remove('');

/// Formas de una respuesta aceptada. El "be" inicial de una expresión
/// ("be fed up") es opcional.
Set<String> _optionForms(String option) => {
  for (final text in [option, _expandContractions(option)]) ...[
    _clean(text),
    _clean(text).replaceFirst(_leadingBe, ''),
  ],
};

/// Compara una respuesta escrita: exacta, con una errata o nada.
MatchResult matchTyped(String input, List<String> accepted) {
  final forms = _answerForms(input);
  if (forms.isEmpty) return const MatchResult(MatchKind.none);

  for (final option in accepted) {
    if (_optionForms(option).any(forms.contains)) {
      return MatchResult(MatchKind.exact, option);
    }
  }
  for (final option in accepted) {
    final target = _clean(option);
    final letters = target.replaceAll(' ', '').length;
    if (letters >= 5 && forms.any((f) => _levenshtein(f, target) == 1)) {
      return MatchResult(MatchKind.typo, option);
    }
  }
  return const MatchResult(MatchKind.none);
}

/// Compara las alternativas del reconocedor de voz: solo coincidencia exacta.
MatchResult matchSpoken(List<String> alternatives, List<String> accepted) {
  final heard = {
    for (final alternative in alternatives) ..._answerForms(alternative),
  };
  for (final option in accepted) {
    if (_optionForms(option).any(heard.contains)) {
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
