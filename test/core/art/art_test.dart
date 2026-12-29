import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/art/level_style.dart';
import 'package:galdi/core/art/postcard_art.dart';
import 'package:galdi/core/art/section_icons.dart';
import 'package:galdi/core/art/vehicle_art.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';
import 'package:xml/xml.dart';

void main() {
  test('cada nivel tiene su color', () {
    expect(cefrLevels.map(levelColor).toSet().length, cefrLevels.length);
  });

  test('los temas y tipos tienen icono; lo desconocido, uno genérico', () {
    expect(sectionIcon('food'), isNot(sectionIcon('home')));
    expect(sectionIcon('verb'), isNot(sectionIcon(null)));
    expect(sectionIcon('desconocido'), sectionIcon(null));
  });

  test('vehículos: SVG válido y con su color', () {
    for (final v in Vehicle.values) {
      for (final c in VehicleColor.values) {
        final svg = vehicleSvg(v, c);
        expect(() => XmlDocument.parse(svg), returnsNormally);
        expect(svg.toUpperCase(), contains(svgHex(c.color)));
      }
    }
  });

  testWidgets('los widgets se construyen', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            VehicleArt(vehicle: Vehicle.balloon, color: VehicleColor.pink),
            PostcardHeader(cefr: 'A1', section: 'family'),
          ],
        ),
      ),
    );
    expect(find.byIcon(sectionIcon('family')), findsOneWidget);
    expect(find.byType(VehicleArt), findsOneWidget);
    expect(find.byType(PostcardHeader), findsOneWidget);
  });
}
