/// Orden de las tarjetas de una sesión con un reintento por palabra.
library;

/// Resultado final de una tarjeta en la sesión.
enum CardOutcome {
  /// Acertada a la primera.
  firstTry,

  /// Fallada y acertada en el reintento.
  recovered,

  /// Fallada dos veces.
  failed,
}

/// Cola de una sesión: al primer fallo la tarjeta vuelve tras [retryGap]
/// tarjetas (al final si quedan menos); al segundo fallo ya no vuelve.
class SessionQueue {
  new(List<int> conceptIds, {this.retryGap = 3})
    : total = conceptIds.length,
      _pending = List.of(conceptIds) {
    if (conceptIds.toSet().length != conceptIds.length) {
      throw ArgumentError.value(conceptIds, 'conceptIds', 'ids repetidos');
    }
  }

  final int retryGap;

  /// Nº de tarjetas distintas de la sesión.
  final int total;

  final List<int> _pending;
  final Set<int> _failedOnce = {};
  final Map<int, CardOutcome> _outcomes = {};

  /// Tarjeta actual, o null si la sesión ha terminado.
  int? get current => _pending.isEmpty ? null : _pending.first;

  /// Intento de la tarjeta actual: 1 o 2.
  int get attempt => _failedOnce.contains(current) ? 2 : 1;

  bool get isFinished => _pending.isEmpty;

  /// Tarjetas con resultado final.
  int get settled => _outcomes.length;

  Map<int, CardOutcome> get outcomes => Map.unmodifiable(_outcomes);

  void answer({required bool correct}) {
    final id = current;
    if (id == null) throw StateError('la sesión ha terminado');
    _pending.removeAt(0);
    final retry = _failedOnce.contains(id);
    if (correct) {
      _outcomes[id] = retry ? CardOutcome.recovered : CardOutcome.firstTry;
    } else if (retry) {
      _outcomes[id] = CardOutcome.failed;
    } else {
      _failedOnce.add(id);
      final at = retryGap < _pending.length ? retryGap : _pending.length;
      _pending.insert(at, id);
    }
  }
}
