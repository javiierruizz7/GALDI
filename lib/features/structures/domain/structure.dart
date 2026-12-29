/// Estructuras gramaticales: explicación breve y ejemplos, por nivel.
library;

class StructureExample {
  const new(this.english, this.spanish);

  final String english;
  final String spanish;
}

class Structure {
  const new({
    required this.title,
    required this.pattern,
    required this.explanation,
    required this.examples,
    this.warning,
  });

  final String title;

  /// Cómo se forma («sujeto + verbo…»).
  final String pattern;
  final String explanation;
  final List<StructureExample> examples;

  /// Error habitual, si lo hay.
  final String? warning;
}

class StructureGroup {
  const new(this.title, this.structures);

  final String title;
  final List<Structure> structures;
}

/// Lee un fichero de `assets/structures/`:
///
/// ```text
/// # Grupo
/// ## Título
/// = cómo se forma
/// Explicación (una o más líneas).
/// - English example | Ejemplo en español
/// ! Error habitual (opcional)
/// ```
List<StructureGroup> parseStructures(String text) {
  final groups = <StructureGroup>[];
  String? title;
  var pattern = '';
  var explanation = <String>[];
  var examples = <StructureExample>[];
  String? warning;

  void flush() {
    if (title == null) return;
    if (groups.isEmpty) throw FormatException('Estructura sin grupo: $title');
    if (pattern.isEmpty || explanation.isEmpty || examples.length < 2) {
      throw FormatException('Estructura incompleta: $title');
    }
    groups.last.structures.add(
      Structure(
        title: title!,
        pattern: pattern,
        explanation: explanation.join(' '),
        examples: examples,
        warning: warning,
      ),
    );
    title = null;
    pattern = '';
    explanation = [];
    examples = [];
    warning = null;
  }

  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('## ')) {
      flush();
      title = line.substring(3);
    } else if (line.startsWith('# ')) {
      flush();
      groups.add(StructureGroup(line.substring(2), []));
    } else if (title == null) {
      throw FormatException('Línea fuera de una estructura: $line');
    } else if (line.startsWith('= ')) {
      pattern = line.substring(2);
    } else if (line.startsWith('! ')) {
      warning = line.substring(2);
    } else if (line.startsWith('- ')) {
      final parts = line.substring(2).split(' | ');
      if (parts.length != 2) throw FormatException('Ejemplo no válido: $line');
      examples.add(StructureExample(parts[0], parts[1]));
    } else {
      explanation.add(line);
    }
  }
  flush();
  return groups;
}
