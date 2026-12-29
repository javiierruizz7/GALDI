import 'package:flutter/material.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/flashcards/domain/answer_matcher.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/session/domain/session_engine.dart';

/// Tras responder: resultado, palabra correcta, IPA, ejemplo y botones.
class RevealPanel extends StatelessWidget {
  const new({
    required this.feedback,
    required this.answerMode,
    required this.canOverride,
    required this.overridden,
    required this.onSpeak,
    required this.onOverride,
    required this.onNext,
    required this.saving,
    required this.offline,
    super.key,
  });

  final AnswerFeedback feedback;
  final AnswerMode answerMode;
  final bool canOverride;
  final bool overridden;
  final VoidCallback onSpeak;
  final VoidCallback onOverride;
  final VoidCallback onNext;
  final bool saving;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final card = feedback.card;
    final f = feedback;
    final heading = switch (f) {
      Correct(match: MatchKind.typo) => 'Casi: era ${card.answer}',
      Correct() => null,
      Wrong(heard: final h?) when h.isNotEmpty =>
        answerMode == AnswerMode.voice ? 'Has dicho “$h”' : 'Has escrito “$h”',
      _ => 'No pasa nada',
    };
    final others = [
      for (final (i, text) in card.accepted.indexed.skip(1))
        if (card.registerOf(i) case final r? when r != card.register)
          '$text (${r.label})'
        else
          text,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (heading != null)
          Text(
            heading,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: f is Correct ? Palette.stampGreen : Palette.orangeStrong,
              fontWeight: FontWeight.w800,
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (f is! Correct || f.match != MatchKind.typo)
              Text(
                card.answer,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Palette.oceanDark,
                ),
              ),
            IconButton(
              tooltip: 'Escuchar',
              onPressed: onSpeak,
              icon: const Icon(Icons.volume_up, color: Palette.ocean),
            ),
          ],
        ),
        if (card.ipa != null)
          Text(
            card.ipa!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Palette.muted),
          ),
        if (card.register case final r?)
          Text(
            'Registro: ${r.label}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Palette.ocean,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        if (others.isNotEmpty)
          Text(
            'También: ${others.join(', ')}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Palette.muted, fontSize: 12),
          ),
        if (card.exampleTarget != null) ...[
          const SizedBox(height: 8),
          Text(
            card.exampleTarget!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
          if (card.exampleSource != null)
            Text(
              card.exampleSource!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Palette.muted, fontSize: 12),
            ),
        ],
        if (canOverride)
          TextButton(
            onPressed: onOverride,
            child: const Text('Me ha entendido mal (era correcto)'),
          ),
        if (overridden)
          const Text(
            'Marcada como correcta',
            textAlign: TextAlign.center,
            style: TextStyle(color: Palette.stampGreen),
          ),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: offline ? Palette.orangeStrong : Palette.sun,
            foregroundColor: offline ? Colors.white : Palette.oceanDark,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onPressed: saving ? null : onNext,
          child: Text(
            offline ? 'Sin conexión, reintentar' : 'Siguiente',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
          ),
        ),
      ],
    );
  }
}
