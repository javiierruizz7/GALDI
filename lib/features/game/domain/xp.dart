/// XP y combo de una sesión (reglas del Plan 3b).
library;

/// Cómo fue una respuesta.
enum AnswerResult { exact, typo, wrong }

/// Acumula el XP y el combo de una sesión, respuesta a respuesta.
class SessionScore {
  int _xp = 0;
  int _combo = 0;
  int _bestCombo = 0;

  int get xp => _xp;

  /// Aciertos seguidos ahora mismo.
  int get combo => _combo;
  int get bestCombo => _bestCombo;

  /// Suma una respuesta y devuelve su XP.
  ///
  /// Acierto exacto al 1.er intento 10; errata o acierto en el reintento 5;
  /// fallo 2. Combo ×2 desde 5 aciertos seguidos y ×3 desde 10 (contando
  /// este). [isNew]: primera respuesta a una palabra nueva, +5 sin combo.
  int add({
    required AnswerResult result,
    required int attempt,
    required bool isNew,
  }) {
    var gained = 0;
    if (result == AnswerResult.wrong) {
      _combo = 0;
      gained = 2;
    } else {
      _combo++;
      if (_combo > _bestCombo) _bestCombo = _combo;
      final base = result == AnswerResult.exact && attempt == 1 ? 10 : 5;
      final multiplier = _combo >= 10
          ? 3
          : _combo >= 5
          ? 2
          : 1;
      gained = base * multiplier;
    }
    if (isNew) gained += 5;
    _xp += gained;
    return gained;
  }
}
