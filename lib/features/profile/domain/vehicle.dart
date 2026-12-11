/// Vehículo (avatar) del usuario y su color.
library;

import 'dart:ui' show Color;

enum Vehicle {
  boat(freeAtStart: true),
  plane(freeAtStart: true),
  balloon(freeAtStart: true),
  submarine(freeAtStart: false),
  train(freeAtStart: false);

  new({required this.freeAtStart});

  /// Se puede elegir desde el principio (el resto se gana en el Plan 3b).
  final bool freeAtStart;

  String get dbValue => name;

  static Vehicle fromDb(String? value) =>
      Vehicle.values.where((v) => v.name == value).firstOrNull ?? Vehicle.boat;
}

enum VehicleColor {
  orange(Color(0xFFFF8A3D)),
  teal(Color(0xFF2BB3C0)),
  pink(Color(0xFFE85A8A)),
  violet(Color(0xFF7D5CE8)),
  yellow(Color(0xFFFFC93C)),
  navy(Color(0xFF0F4C81)),

  /// Especiales (se desbloquean en el Plan 3b).
  gold(Color(0xFFE0B000), freeAtStart: false),
  night(Color(0xFF1B1B3A), freeAtStart: false);

  new(this.color, {this.freeAtStart = true});

  /// Se puede elegir desde el principio.
  final bool freeAtStart;

  final Color color;

  String get dbValue => name;

  static VehicleColor fromDb(String? value) =>
      VehicleColor.values.where((c) => c.name == value).firstOrNull ??
      VehicleColor.orange;
}
