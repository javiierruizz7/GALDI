/// Isla ilustrada: paisaje del mar, construcciones de la fase y emblema del
/// tema. Estilo plano geométrico (bocetos en docs/superpowers/mockups/).
library;

// Marcado SVG troceado en literales: los espacios entre trozos no hacen falta.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:galdi/core/art/sea_style.dart';
import 'package:galdi/features/map/domain/island_phase.dart';

const _viewBox = '0 -30 120 110';

/// Contenido (sin `<svg>`) de una isla en coordenadas del viewBox
/// `0 -30 120 110`. Lo reutiliza la cabecera de la postal.
String islandGroup({
  required IslandPhase phase,
  required SeaStyle sea,
  required String topicIcon,
}) {
  final sand = svgHex(sea.sand);
  final ground = svgHex(sea.ground);
  return '<ellipse cx="60" cy="78" rx="56" ry="20" fill="$sand"/>'
      '<ellipse cx="60" cy="71" rx="48" ry="15" fill="$ground"/>'
      '${_landscape(sea)}${_buildings(phase)}${_flag(topicIcon)}';
}

String islandSvg({
  required IslandPhase phase,
  required SeaStyle sea,
  required String topicIcon,
}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$_viewBox">'
    '${islandGroup(phase: phase, sea: sea, topicIcon: topicIcon)}</svg>';

String _landscape(SeaStyle sea) {
  final a = svgHex(sea.accent);
  return switch (sea.landscape) {
    'tropical' =>
      '<path d="M100 72 Q101 60 100 52" stroke="#8A5A2B" stroke-width="2" '
          'fill="none"/><path d="M100 52 q-7 -1 -9 3 M100 52 q7 -1 9 3 '
          'M100 52 q-3 -5 -7 -5 M100 52 q3 -5 7 -5" stroke="$a" '
          'stroke-width="2.5" fill="none" stroke-linecap="round"/>',
    'costa' =>
      '<rect x="98.8" y="64" width="2.4" height="8" fill="#8A5A2B"/>'
          '<circle cx="100" cy="61" r="6" fill="$a"/>',
    'bosque' =>
      '<polygon points="92,72 100,52 108,72" fill="$a"/>'
          '<polygon points="102,72 108,58 114,72" fill="#1F5E3A"/>',
    'nieve' =>
      '<polygon points="92,72 100,54 108,72" fill="$a"/>'
          '<polygon points="96.5,62 100,54 103.5,62" fill="#FFFFFF"/>',
    _ =>
      '<polygon points="90,73 99,54 105,54 114,73" fill="#5A4640"/>'
          '<polygon points="99,54 102,50 105,54" fill="$a"/>'
          '<circle cx="102" cy="45" r="2.5" fill="$a" opacity=".7"/>',
  };
}

String _buildings(IslandPhase phase) => switch (phase) {
  IslandPhase.campfire =>
    '<polygon points="52,70 60,54 68,70" fill="#FF8A3D"/>'
        '<polygon points="55,70 60,60 65,70" fill="#FFC93C"/>'
        '<rect x="48" y="69" width="24" height="3" rx="1.5" fill="#8A5A2B"/>',
  IslandPhase.huts =>
    '<polygon points="34,70 46,52 58,70" fill="#C9A26A"/>'
        '<polygon points="40,70 46,60 52,70" fill="#8A5A2B"/>'
        '<rect x="62" y="58" width="22" height="12" fill="#C9A26A"/>'
        '<polygon points="59,59 73,48 87,59" fill="#2BB3A3"/>'
        '<rect x="70" y="62" width="6" height="8" fill="#8A5A2B"/>',
  IslandPhase.houses =>
    '<rect x="30" y="52" width="26" height="18" fill="#FFFFFF"/>'
        '<polygon points="26,53 43,40 60,53" fill="#FF8A3D"/>'
        '<rect x="39" y="60" width="7" height="10" fill="#0F4C81"/>'
        '<rect x="64" y="56" width="22" height="14" fill="#FFC93C"/>'
        '<polygon points="61,57 75,46 89,57" fill="#E8590C"/>'
        '<rect x="70" y="60" width="6" height="5" fill="#FFFFFF"/>',
  IslandPhase.buildings =>
    '<rect x="28" y="36" width="22" height="34" fill="#2BB3C0"/>'
        '${_windows(32, 40, 2, 3, 9, 9)}'
        '<rect x="54" y="46" width="24" height="24" fill="#FF8A3D"/>'
        '${_windows(58, 50, 2, 2, 10, 9)}'
        '<rect x="80" y="56" width="12" height="14" fill="#FFFFFF"/>'
        '<polygon points="78,57 86,50 94,57" fill="#0F4C81"/>',
  IslandPhase.city =>
    '<rect x="26" y="30" width="16" height="40" fill="#0F4C81"/>'
        '<rect x="44" y="12" width="20" height="58" fill="#2BB3C0"/>'
        '<polygon points="44,12 54,2 64,12" fill="#FFC93C"/>'
        '<rect x="53" y="-6" width="2" height="8" fill="#0A2C4A"/>'
        '<rect x="66" y="26" width="16" height="44" fill="#FF8A3D"/>'
        '<rect x="84" y="46" width="10" height="24" fill="#FFFFFF"/>'
        '${_windows(29, 34, 2, 3, 6, 10)}${_windows(48, 18, 2, 4, 8, 10)}'
        '${_windows(69, 30, 2, 3, 6, 10)}'
        '<polygon points="54,-14 56,-10 60,-10 57,-7 58,-3 54,-5 50,-3 51,-7 '
        '48,-10 52,-10" fill="#FFC93C"/>',
};

String _windows(double x, double y, int cols, int rows, double dx, double dy) {
  final b = StringBuffer();
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      b.write(
        '<rect x="${x + c * dx}" y="${y + r * dy}" width="4" height="4" '
        'fill="#FFF1C4"/>',
      );
    }
  }
  return b.toString();
}

/// Banderín con el emblema del tema (centro del emblema en 24,46).
String _flag(String icon) =>
    '<rect x="13" y="40" width="1.6" height="32" fill="#0A2C4A"/>'
    '<rect x="14.6" y="39" width="19" height="14" rx="2" fill="#FFFFFF" '
    'stroke="#0A2C4A" stroke-width=".8"/>${_emblem(icon)}';

String _emblem(String icon) => switch (icon) {
  'family' =>
    '<circle cx="21" cy="43.5" r="2" fill="#E8590C"/>'
        '<circle cx="27.5" cy="44.5" r="1.6" fill="#0F4C81"/>'
        '<rect x="19" y="46" width="4" height="4.5" rx="1" fill="#E8590C"/>'
        '<rect x="26" y="46.5" width="3.2" height="4" rx="1" fill="#0F4C81"/>',
  'food' =>
    '<circle cx="24" cy="47" r="3.6" fill="#E8590C"/>'
        '<ellipse cx="25.8" cy="42.6" rx="1.8" ry="1" fill="#1F9486"/>',
  'clothes' =>
    '<polygon points="20,43 22.5,42 25.5,42 28,43 29,46 27,46.5 27,51 '
        '21,51 21,46.5 19,46" fill="#2BB3C0"/>',
  'home' =>
    '<rect x="20.5" y="46" width="7" height="5" fill="#FFC93C"/>'
        '<polygon points="19,46.5 24,42 29,46.5" fill="#E8590C"/>',
  'school' =>
    '<rect x="19" y="42.5" width="5" height="8" fill="#0F4C81"/>'
        '<rect x="24" y="42.5" width="5" height="8" fill="#2BB3C0"/>',
  'travel' =>
    '<rect x="19.5" y="44" width="9" height="6.5" rx="1" fill="#FF8A3D"/>'
        '<rect x="22.3" y="42" width="3.4" height="2.2" fill="none" '
        'stroke="#0A2C4A" stroke-width=".8"/>',
  _ =>
    '<polygon points="24,41.5 25.4,44.8 29,45 26.2,47.3 27.1,50.8 24,48.8 '
        '20.9,50.8 21.8,47.3 19,45 22.6,44.8" fill="#FFC93C"/>',
};

class IslandArt extends StatelessWidget {
  const new({
    required this.phase,
    required this.sea,
    required this.topicIcon,
    this.size = 120,
    super.key,
  });

  final IslandPhase phase;
  final SeaStyle sea;
  final String topicIcon;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    islandSvg(phase: phase, sea: sea, topicIcon: topicIcon),
    width: size,
    height: size * 110 / 120,
  );
}
