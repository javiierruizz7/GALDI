/// «Nv 3» con un aro que muestra cuánto falta para el siguiente nivel.
library;

import 'package:flutter/material.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/game/domain/levels.dart';

class LevelBadge extends StatelessWidget {
  const new({required this.xp, super.key});

  final int xp;

  @override
  Widget build(BuildContext context) {
    final p = levelProgress(xp);
    return Tooltip(
      message: p.needed == 0
          ? '$xp XP'
          : '$xp XP · faltan ${p.needed - p.into} para el nivel ${p.level + 1}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              value: p.needed == 0 ? 1 : p.into / p.needed,
              strokeWidth: 3,
              backgroundColor: Colors.white24,
              color: Palette.sun,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Nv ${p.level}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
