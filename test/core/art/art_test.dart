import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/art/island_art.dart';
import 'package:galdi/core/art/postcard_art.dart';
import 'package:galdi/core/art/sea_style.dart';
import 'package:galdi/core/art/vehicle_art.dart';
import 'package:galdi/features/map/domain/island_phase.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';
import 'package:xml/xml.dart';

const icons = [
  'family',
  'food',
  'clothes',
  'home',
  'school',
  'travel',
  'desconocido',
];
const levels = ['A1', 'A2', 'B1', 'B2', 'C1'];

void main() {
  test('islas: SVG válido para cada fase × mar × emblema', () {
    for (final phase in IslandPhase.values) {
      for (final cefr in levels) {
        for (final icon in icons) {
          final svg = islandSvg(
            phase: phase,
            sea: SeaStyle.forCefr(cefr),
            topicIcon: icon,
          );
          expect(
            () => XmlDocument.parse(svg),
            returnsNormally,
            reason: '$phase $cefr $icon',
          );
        }
      }
    }
  });

  test('cada fase dibuja algo distinto', () {
    final sea = SeaStyle.forCefr('A1');
    final svgs = IslandPhase.values
        .map((p) => islandSvg(phase: p, sea: sea, topicIcon: 'food'))
        .toSet();
    expect(svgs.length, IslandPhase.values.length);
  });

  test('cada mar tiene su paisaje y un nombre', () {
    final styles = levels.map(SeaStyle.forCefr).toList();
    expect(styles.map((s) => s.ground).toSet().length, levels.length);
    expect(styles.map((s) => s.landscape).toList(), [
      'tropical',
      'costa',
      'bosque',
      'nieve',
      'volcán',
    ]);
    expect(SeaStyle.forCefr('C2').landscape, 'volcán');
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

  test('cabecera de postal: SVG válido', () {
    final svg = postcardHeaderSvg(
      phase: IslandPhase.houses,
      sea: SeaStyle.forCefr('A2'),
      topicIcon: 'food',
    );
    expect(() => XmlDocument.parse(svg), returnsNormally);
  });

  testWidgets('los widgets se construyen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            IslandArt(
              phase: IslandPhase.city,
              sea: SeaStyle.forCefr('B2'),
              topicIcon: 'travel',
            ),
            const VehicleArt(
              vehicle: Vehicle.balloon,
              color: VehicleColor.pink,
            ),
            PostcardHeader(
              phase: IslandPhase.campfire,
              sea: SeaStyle.forCefr('A1'),
              topicIcon: 'family',
            ),
          ],
        ),
      ),
    );
    expect(find.byType(IslandArt), findsOneWidget);
    expect(find.byType(VehicleArt), findsOneWidget);
    expect(find.byType(PostcardHeader), findsOneWidget);
  });
}
