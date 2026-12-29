/// Vehículo y @nick, nivel de juego y racha.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/art/vehicle_art.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/game/presentation/level_badge.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/progress/data/progress_repository.dart';

class PlayerBar extends ConsumerWidget {
  const new({super.key});

  static const _style = TextStyle(
    color: Colors.white,
    fontSize: 14,
    fontWeight: FontWeight.w800,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).value;
    final streak = ref.watch(streakProvider).value;
    final player = ref.watch(playerProvider).value;
    return DefaultTextStyle.merge(
      style: _style,
      child: Row(
        children: [
          if (profile != null) ...[
            VehicleArt(
              vehicle: profile.vehicle,
              color: profile.color,
              size: 30,
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              profile == null ? '' : '@${profile.nickname ?? ''}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (player != null) ...[
            LevelBadge(xp: player.xpTotal),
            const SizedBox(width: 12),
          ],
          if (streak != null)
            Tooltip(
              message: 'Racha',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department,
                    size: 20,
                    color: streak.practicedToday ? Palette.sun : Colors.white54,
                  ),
                  const SizedBox(width: 4),
                  Text('${streak.current}'),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
