/// Franja ilustrada de la postal: cielo, sol, mar y la isla de la palabra.
library;

// Marcado SVG troceado en literales: los espacios entre trozos no hacen falta.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:galdi/core/art/island_art.dart';
import 'package:galdi/core/art/sea_style.dart';
import 'package:galdi/features/map/domain/island_phase.dart';

String postcardHeaderSvg({
  required IslandPhase phase,
  required SeaStyle sea,
  required String topicIcon,
}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 220 80" '
    'preserveAspectRatio="xMidYMid slice">'
    '<rect width="220" height="80" fill="#2BB3C0"/>'
    '<circle cx="190" cy="20" r="11" fill="#FFC93C"/>'
    '<rect y="56" width="220" height="24" fill="${svgHex(sea.water)}"/>'
    '<g transform="translate(55 6) scale(0.72)">'
    '${islandGroup(phase: phase, sea: sea, topicIcon: topicIcon)}</g></svg>';

class PostcardHeader extends StatelessWidget {
  const new({
    required this.phase,
    required this.sea,
    required this.topicIcon,
    super.key,
  });

  final IslandPhase phase;
  final SeaStyle sea;
  final String topicIcon;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 220 / 80,
    child: SvgPicture.string(
      postcardHeaderSvg(phase: phase, sea: sea, topicIcon: topicIcon),
      fit: BoxFit.cover,
    ),
  );
}
