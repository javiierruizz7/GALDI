import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/game/data/game_sounds.dart';
import 'package:galdi/features/game/domain/achievements.dart';
import 'package:galdi/features/game/domain/levels.dart';
import 'package:galdi/features/progress/data/progress_repository.dart';
import 'package:galdi/features/session/data/session_repository.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:galdi/features/session/domain/session_summary.dart';
import 'package:go_router/go_router.dart';

const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

String formatDuration(Duration d) {
  final m = d.inMinutes;
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return m == 0 ? '$s s' : '$m min $s s';
}

/// Resumen al terminar: «Diario de viaje». Cierra la sesión en la BD
/// (una sola vez) y muestra la racha ya actualizada.
class JournalScreen extends ConsumerStatefulWidget {
  const new({required this.done, super.key});

  final FinishedSession done;

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  StreakInfo? _streak;
  bool _dayAdded = false;
  bool _saveFailed = false;
  List<Achievement> _earned = const [];
  int? _newLevel;

  @override
  void initState() {
    super.initState();
    unawaited(_close());
  }

  Future<void> _close() async {
    final progress = ref.read(progressRepositoryProvider);
    final repo = ref.read(sessionRepositoryProvider);
    final game = ref.read(gameRepositoryProvider);
    Future<int?> xpNow() async {
      try {
        return (await game.player()).xpTotal;
      } on Exception {
        return null;
      }
    }

    final xpBefore = await xpNow();
    StreakInfo? before;
    try {
      before = await progress.streak();
    } on Exception {
      before = null;
    }
    var saved = false;
    var codes = const <String>[];
    for (var i = 0; i < 2 && !saved; i++) {
      try {
        codes = await repo.finish(widget.done.sessionId, widget.done.summary);
        saved = true;
      } on Exception {
        // Se reintenta una vez; después, aviso sin bloquear.
      }
    }
    StreakInfo? after;
    try {
      after = await progress.streak();
    } on Exception {
      after = null;
    }
    final xpAfter = saved ? await xpNow() : null;
    final levelUp =
        xpBefore != null &&
        xpAfter != null &&
        levelForXp(xpAfter) > levelForXp(xpBefore);
    // Las secciones, la racha y el jugador cambian al terminar: que se
    // vuelvan a pedir.
    ref
      ..invalidate(sectionsProvider)
      ..invalidate(streakProvider)
      ..invalidate(playerProvider);
    if (!mounted) return;
    if (levelUp) {
      unawaited(ref.read(gameSoundsProvider).play(GameSound.levelUp));
    }
    setState(() {
      _saveFailed = !saved;
      _earned = [for (final c in codes) ?achievementByCode(c)];
      _newLevel = levelUp ? levelForXp(xpAfter) : null;
      _streak = after;
      _dayAdded =
          before != null &&
          !before.practicedToday &&
          (after?.practicedToday ?? false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.done.summary;
    final today = DateTime.now();
    return Scaffold(
      backgroundColor: Palette.ocean,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                decoration: BoxDecoration(
                  color: Palette.paper,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: CustomPaint(
                  painter: _NotebookLines(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Diario de viaje',
                        style: TextStyle(
                          color: Palette.oceanDark,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${today.day} de ${_months[today.month - 1]} '
                        'de ${today.year}',
                        style: const TextStyle(color: Palette.muted),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final c in s.stamped)
                            _MiniPostcard(card: c, stamped: true),
                          for (final c in s.failedCards)
                            _MiniPostcard(card: c, stamped: false),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _Figure('Aciertos a la primera', s.firstTryCorrect),
                      _Figure('Recuperadas', s.recovered),
                      _Figure('Falladas', s.failed),
                      _Row('Tiempo', formatDuration(s.duration)),
                      _Row('XP ganados', '+${s.xp}'),
                      _Figure('Mejor combo', s.bestCombo),
                      if (s.goldStamps.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Nuevos sellos de oro',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Palette.oceanDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final c in s.goldStamps)
                              _MiniPostcard(card: c, stamped: true, gold: true),
                          ],
                        ),
                      ],
                      if (_newLevel != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            '¡Nivel $_newLevel!',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: Palette.oceanDark,
                            ),
                          ),
                        ),
                      if (_earned.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          '¡Nuevo sello en tu pasaporte!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Palette.stampGreen,
                          ),
                        ),
                        for (final a in _earned)
                          ListTile(
                            dense: true,
                            leading: Icon(a.icon, color: _gold),
                            title: Text(a.title),
                            subtitle: Text(a.description),
                          ),
                      ],
                      const SizedBox(height: 14),
                      if (_streak != null)
                        Text(
                          '🔥 ${_streak!.current} '
                          '${_streak!.current == 1 ? 'día' : 'días'}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Palette.orangeStrong,
                          ),
                        ),
                      if (_dayAdded)
                        const Text(
                          '¡Día sumado a tu racha!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Palette.stampGreen,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      if (_saveFailed)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'No se ha podido guardar el final de la sesión',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Palette.orangeStrong),
                          ),
                        ),
                      const SizedBox(height: 18),
                      if (s.failedCards.isNotEmpty) ...[
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Palette.sun,
                            foregroundColor: Palette.oceanDark,
                          ),
                          onPressed: () => context.pushReplacement(
                            '/session',
                            extra: RetryRequest(
                              s.failedCards,
                              mode: widget.done.mode,
                            ),
                          ),
                          child: const Text('Repasar las falladas'),
                        ),
                        const SizedBox(height: 8),
                      ],
                      OutlinedButton(
                        onPressed: () => context.go('/practice'),
                        child: const Text('Volver a las tarjetas'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _gold = Color(0xFFE0B000);

class _MiniPostcard extends StatelessWidget {
  const new({required this.card, required this.stamped, this.gold = false});

  final SessionCard card;
  final bool stamped;

  /// Sello de oro: la palabra pasó a dominada en esta sesión.
  final bool gold;

  @override
  Widget build(BuildContext context) => Container(
    width: 96,
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: gold ? _gold : const Color(0xFFE6DCC4)),
    ),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              card.prompt,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
            Text(
              card.answer,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Palette.muted, fontSize: 11),
            ),
          ],
        ),
        if (stamped)
          Positioned(
            right: -4,
            top: -6,
            child: Icon(
              gold ? Icons.workspace_premium : Icons.verified,
              key: Key('${gold ? 'gold' : 'stamp'}-${card.conceptId}'),
              size: 20,
              color: gold ? _gold : Palette.stampGreen,
            ),
          ),
      ],
    ),
  );
}

class _Figure extends StatelessWidget {
  const new(this.label, this.value);

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => _Row(label, '$value');
}

class _Row extends StatelessWidget {
  const new(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            color: Palette.oceanDark,
          ),
        ),
      ],
    ),
  );
}

/// Renglones suaves de cuaderno.
class _NotebookLines extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x14000000)
      ..strokeWidth = 1;
    for (var y = 28.0; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_NotebookLines oldDelegate) => false;
}
