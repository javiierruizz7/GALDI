import 'package:flutter/material.dart';
import 'package:galdi/core/art/postcard_art.dart';
import 'package:galdi/core/art/sea_style.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/map/domain/island.dart';
import 'package:galdi/features/map/domain/island_phase.dart';
import 'package:galdi/features/session/domain/session_card.dart';

/// La tarjeta como postal: ilustración de su isla, etiqueta y palabra.
class Postcard extends StatelessWidget {
  const new({
    required this.card,
    this.island,
    this.secondChance = false,
    this.stamp,
    super.key,
  });

  final SessionCard card;

  /// Isla de la palabra (null si no se conoce: postal genérica).
  final Island? island;
  final bool secondChance;

  /// Sello sobre la postal (aparece al responder).
  final Widget? stamp;

  @override
  Widget build(BuildContext context) {
    final kind = card.kind == 'new' ? 'NUEVA' : 'REPASO';
    final where = island == null ? '' : ' · ${island!.topicName.toUpperCase()}';
    return Transform.rotate(
      angle: -0.015,
      child: Container(
        decoration: BoxDecoration(
          color: Palette.paper,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PostcardHeader(
                  phase: island?.phase ?? IslandPhase.campfire,
                  sea: SeaStyle.forCefr(card.cefr),
                  topicIcon: island?.topicIcon ?? 'generic',
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${card.cefr}$where · $kind',
                        style: const TextStyle(
                          color: Palette.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      if (secondChance)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text(
                            'Segunda oportunidad',
                            style: TextStyle(
                              color: Palette.orangeStrong,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        card.prompt,
                        style: const TextStyle(
                          color: Palette.oceanDark,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (card.hint != null)
                        Text(
                          card.hint!,
                          style: const TextStyle(color: Palette.muted),
                        ),
                      const SizedBox(height: 6),
                      const Text(
                        'Dilo en inglés',
                        style: TextStyle(
                          color: Palette.teal,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (stamp != null) Positioned(right: 14, bottom: 14, child: stamp!),
          ],
        ),
      ),
    );
  }
}

/// Sello circular inclinado: verde «¡BIEN!».
class GoodStamp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -0.25,
    child: Container(
      width: 74,
      height: 74,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Palette.stampGreen, width: 4),
      ),
      child: const Text(
        '¡BIEN!',
        style: TextStyle(
          color: Palette.stampGreen,
          fontWeight: FontWeight.w900,
          fontSize: 16,
        ),
      ),
    ),
  );
}
