import 'package:flutter/material.dart';
import 'package:galdi/core/art/sea_style.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/map/domain/world_map.dart';

/// Lista de mares para saltar a cualquiera, y «Volver a mi destino».
class CompassSheet extends StatelessWidget {
  const new({
    required this.map,
    required this.onSea,
    required this.onDestination,
    super.key,
  });

  final WorldMap map;
  final void Function(String cefr) onSea;
  final VoidCallback onDestination;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Brújula',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            for (final sea in map.seas)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: SeaStyle.forCefr(sea.cefr).water,
                  child: Text(
                    sea.cefr,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
                title: Text(
                  'Mar ${sea.cefr} · ${SeaStyle.forCefr(sea.cefr).landscape}',
                ),
                subtitle: Text(_summary(sea)),
                onTap: () {
                  Navigator.of(context).pop();
                  onSea(sea.cefr);
                },
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: map.next == null && map.lastPracticed == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      onDestination();
                    },
              icon: const Icon(Icons.flag, color: Palette.oceanDark),
              label: const Text('Volver a mi destino'),
            ),
          ],
        ),
      ),
    );
  }
}

String _summary(Sea sea) {
  final pct = sea.total == 0 ? 0 : (100 * sea.learned / sea.total).round();
  final n = sea.islandCount;
  return '$pct % · $n ${n == 1 ? 'isla' : 'islas'}';
}
