/// Registro de una respuesta: cuándo suena natural usarla.
library;

enum WordRegister {
  formal('formal'),
  informal('informal'),

  /// Vale para ambos.
  neutral('indiferente');

  new(this.label);

  final String label;

  /// Null si no lo lleva (casi todas las palabras) o no se reconoce.
  static WordRegister? fromDb(String? v) => values.asNameMap()[v];
}
