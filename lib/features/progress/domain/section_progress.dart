/// Progreso de una sección de tarjetas (nivel, tema o tipo de palabra).
library;

import 'package:galdi/features/practice/domain/practice_filter.dart';

class SectionProgress {
  const new({
    required this.cefr,
    required this.kind,
    required this.value,
    required this.label,
    required this.total,
    this.seen = 0,
    this.learned = 0,
    this.mastered = 0,
    this.due = 0,
  });

  /// Fila de `get_sections`.
  factory fromRow(Map<String, dynamic> r) => SectionProgress(
    cefr: r['cefr'] as String,
    kind: FilterKind.fromDb(r['kind'] as String),
    value: r['value'] as String,
    label: r['label'] as String,
    total: (r['total'] as num).toInt(),
    seen: (r['seen'] as num).toInt(),
    learned: (r['learned'] as num).toInt(),
    mastered: (r['mastered'] as num).toInt(),
    due: (r['due'] as num).toInt(),
  );

  /// Nivel, o null si suma todos.
  final String? cefr;
  final FilterKind kind;
  final String value;
  final String label;
  final int total;
  final int seen;
  final int learned;
  final int mastered;
  final int due;

  /// La misma sección sumando [other] (otro nivel).
  SectionProgress _plus(SectionProgress other) => SectionProgress(
    cefr: null,
    kind: kind,
    value: value,
    label: label,
    total: total + other.total,
    seen: seen + other.seen,
    learned: learned + other.learned,
    mastered: mastered + other.mastered,
    due: due + other.due,
  );
}

/// Todas las secciones con su progreso, en el orden en que llegan.
class Sections {
  const new(this.all);

  final List<SectionProgress> all;

  List<SectionProgress> get levels => [
    for (final s in all)
      if (s.kind == FilterKind.level) s,
  ];

  int get learned => levels.fold(0, (n, s) => n + s.learned);
  int get mastered => levels.fold(0, (n, s) => n + s.mastered);
  int get due => levels.fold(0, (n, s) => n + s.due);

  /// Secciones de tipo [kind] del nivel [cefr], o sumando todos los niveles si
  /// es null.
  List<SectionProgress> of(FilterKind kind, String? cefr) {
    final rows = all.where((s) => s.kind == kind);
    if (cefr != null) {
      return [
        for (final s in rows)
          if (s.cefr == cefr) s,
      ];
    }
    final merged = <String, SectionProgress>{};
    for (final s in rows) {
      merged[s.value] = merged[s.value]?._plus(s) ?? s;
    }
    return merged.values.toList();
  }

  /// Primer nivel desde [start] con palabras sin ver; si no queda ninguno, el
  /// último (o [start] si no hay contenido).
  String currentLevel(String start) {
    final from = levels.where((s) => s.cefr!.compareTo(start) >= 0);
    return from.where((s) => s.seen < s.total).firstOrNull?.cefr ??
        from.lastOrNull?.cefr ??
        start;
  }
}
