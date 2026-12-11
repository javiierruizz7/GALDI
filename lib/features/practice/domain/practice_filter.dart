/// Filtros de la práctica libre y del diccionario.
library;

import 'package:flutter/foundation.dart';

enum FilterKind {
  level,
  topic,
  pos;

  static FilterKind fromDb(String v) => values.byName(v);
}

@immutable
class PracticeFilter {
  const new({
    this.levels = const {},
    this.topics = const {},
    this.pos = const {},
  });

  final Set<String> levels;

  /// Slugs de tema.
  final Set<String> topics;

  /// Tipos de palabra (`noun`, `verb`, `phrase`…).
  final Set<String> pos;

  /// Sin filtros: todo el vocabulario («General»).
  bool get isEmpty => levels.isEmpty && topics.isEmpty && pos.isEmpty;

  Set<String> of(FilterKind k) => switch (k) {
    FilterKind.level => levels,
    FilterKind.topic => topics,
    FilterKind.pos => pos,
  };

  /// Añade o quita [value] del grupo [k].
  PracticeFilter toggle(FilterKind k, String value) {
    Set<String> flip(Set<String> s) =>
        s.contains(value) ? ({...s}..remove(value)) : {...s, value};
    return PracticeFilter(
      levels: k == FilterKind.level ? flip(levels) : levels,
      topics: k == FilterKind.topic ? flip(topics) : topics,
      pos: k == FilterKind.pos ? flip(pos) : pos,
    );
  }

  /// Para la RPC: null si el grupo está vacío.
  static List<String>? param(Set<String> s) =>
      s.isEmpty ? null : (s.toList()..sort());

  @override
  bool operator ==(Object other) =>
      other is PracticeFilter &&
      setEquals(other.levels, levels) &&
      setEquals(other.topics, topics) &&
      setEquals(other.pos, pos);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(levels),
    Object.hashAllUnordered(topics),
    Object.hashAllUnordered(pos),
  );
}
