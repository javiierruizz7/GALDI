/// Vehículos (avatar): barco, avión, globo, submarino y tren.
library;

// Marcado SVG troceado en literales: los espacios entre trozos no hacen falta.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';

/// `#RRGGBB` de un color, para escribir SVG.
String svgHex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'
        .toUpperCase();

/// SVG (viewBox 0 0 28 24) de [vehicle] con su color principal.
String vehicleSvg(Vehicle vehicle, VehicleColor color) {
  final c = svgHex(color.color);
  const line = '#0A2C4A';
  final body = switch (vehicle) {
    Vehicle.boat =>
      '<path d="M2 15h24l-4 7H6z" fill="$c"/>'
          '<path d="M13 2v12H5z" fill="#FFC93C"/>'
          '<path d="M15 4v10h7z" fill="#FFFFFF" stroke="$line" '
          'stroke-width=".8"/>',
    Vehicle.plane =>
      '<ellipse cx="14" cy="12" rx="12" ry="3.5" fill="#FFFFFF" '
          'stroke="$line" stroke-width=".8"/>'
          '<polygon points="11,12 17,12 13,22 9.5,22" fill="$c"/>'
          '<polygon points="11,12 17,12 13,3 9.5,3" fill="$c"/>'
          '<polygon points="2,12 3.5,6 6.5,12" fill="$c"/>'
          '<circle cx="22" cy="11.5" r="1.3" fill="$line"/>',
    Vehicle.balloon =>
      '<circle cx="14" cy="9" r="8.5" fill="$c"/>'
          '<path d="M14 .5c-4 3-4 14 0 17c4-3 4-14 0-17z" fill="#FFC93C"/>'
          '<line x1="8" y1="15" x2="11" y2="20" stroke="$line" '
          'stroke-width=".8"/>'
          '<line x1="20" y1="15" x2="17" y2="20" stroke="$line" '
          'stroke-width=".8"/>'
          '<rect x="10.5" y="20" width="7" height="4" fill="#8A5A2B"/>',
    Vehicle.submarine =>
      '<ellipse cx="14" cy="15" rx="12" ry="6" fill="$c"/>'
          '<rect x="11" y="6" width="7" height="6" rx="1.5" fill="$c"/>'
          '<rect x="15" y="2" width="1.6" height="5" fill="$line"/>'
          '<circle cx="9" cy="15" r="2" fill="#FFFFFF"/>'
          '<circle cx="15" cy="15" r="2" fill="#FFFFFF"/>'
          '<circle cx="21" cy="15" r="2" fill="#FFFFFF"/>',
    Vehicle.train =>
      '<rect x="3" y="7" width="15" height="11" rx="2" fill="$c"/>'
          '<rect x="18" y="11" width="7" height="7" fill="$c"/>'
          '<rect x="6" y="9" width="5" height="4" fill="#FFFFFF"/>'
          '<rect x="20" y="5" width="3" height="6" fill="$line"/>'
          '<circle cx="8" cy="20" r="2.5" fill="$line"/>'
          '<circle cx="16" cy="20" r="2.5" fill="$line"/>'
          '<circle cx="22" cy="20" r="2" fill="$line"/>',
  };
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">'
      '$body</svg>';
}

class VehicleArt extends StatelessWidget {
  const new({
    required this.vehicle,
    required this.color,
    this.size = 32,
    super.key,
  });

  final Vehicle vehicle;
  final VehicleColor color;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    vehicleSvg(vehicle, color),
    width: size,
    height: size * 24 / 28,
  );
}
