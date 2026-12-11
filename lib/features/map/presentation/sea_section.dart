import 'package:flutter/material.dart';
import 'package:galdi/core/art/island_art.dart';
import 'package:galdi/core/art/sea_style.dart';
import 'package:galdi/core/art/vehicle_art.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/map/domain/island.dart';
import 'package:galdi/features/map/domain/world_map.dart';
import 'package:galdi/features/profile/domain/profile.dart';

/// Texto de cabecera de un mar: «Mar A2 · 140 / 900 palabras · 45 islas».
String seaHeader(Sea sea) {
  final n = sea.islandCount;
  return 'Mar ${sea.cefr} · ${sea.learned} / ${sea.total} palabras · '
      '$n ${n == 1 ? 'isla' : 'islas'}';
}

/// Un mar: cabecera y sus archipiélagos con las islas en zigzag.
class SeaSection extends StatelessWidget {
  const new({
    required this.sea,
    required this.islandKey,
    required this.onTapIsland,
    this.profile,
    super.key,
  });

  final Sea sea;
  final GlobalKey Function(int lessonId) islandKey;
  final void Function(Island) onTapIsland;
  final Profile? profile;

  @override
  Widget build(BuildContext context) {
    final style = SeaStyle.forCefr(sea.cefr);
    return Container(
      color: style.water,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            seaHeader(sea),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          Text(
            'Paisaje: ${style.landscape}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          for (final a in sea.archipelagos) ...[
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'Archipiélago ${a.topicName}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            for (final island in a.islands)
              IslandTile(
                key: islandKey(island.lessonId),
                island: island,
                style: style,
                profile: profile,
                onTap: () => onTapIsland(island),
              ),
          ],
        ],
      ),
    );
  }
}

const _zigzag = [-0.65, 0.6, 0.0];

class IslandTile extends StatelessWidget {
  const new({
    required this.island,
    required this.style,
    required this.onTap,
    this.profile,
    super.key,
  });

  final Island island;
  final SeaStyle style;
  final VoidCallback onTap;
  final Profile? profile;

  @override
  Widget build(BuildContext context) {
    final progress = island.total == 0 ? 0.0 : island.learned / island.total;
    return Align(
      alignment: Alignment(_zigzag[island.lessonId % 3], 0),
      child: GestureDetector(
        key: Key('island-${island.lessonId}'),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (island.isNext)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.sun,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text(
                    'Tu siguiente destino',
                    style: TextStyle(
                      color: Palette.oceanDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IslandArt(
                    phase: island.phase,
                    sea: style,
                    topicIcon: island.topicIcon,
                    size: 130,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 30,
                    child: _Ring(value: progress, complete: island.isComplete),
                  ),
                  if (island.due > 0)
                    Positioned(
                      right: -6,
                      bottom: 52,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Palette.orangeStrong,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${island.due}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  if (island.isLastPracticed && profile != null)
                    Positioned(
                      left: -18,
                      bottom: 4,
                      child: VehicleArt(
                        vehicle: profile!.vehicle,
                        color: profile!.color,
                        size: 34,
                      ),
                    ),
                ],
              ),
              Text(
                'Isla ${island.lessonOrd}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const new({required this.value, required this.complete});

  final double value;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: complete
          ? const Icon(Icons.star_rounded, size: 18, color: Palette.sunShadow)
          : CircularProgressIndicator(
              value: value,
              strokeWidth: 4,
              backgroundColor: const Color(0xFFEADFC6),
              color: Palette.sun,
            ),
    );
  }
}
