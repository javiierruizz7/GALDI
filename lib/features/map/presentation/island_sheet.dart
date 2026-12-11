import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/art/island_art.dart';
import 'package:galdi/core/art/sea_style.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/map/domain/island.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:go_router/go_router.dart';

Future<void> showIslandSheet(BuildContext context, Island island) {
  final router = GoRouter.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Palette.paper,
    builder: (_) => IslandSheet(
      island: island,
      onPractice: (mode) =>
          router.push('/session', extra: LessonRequest(island, mode: mode)),
    ),
  );
}

/// Ficha de una isla: progreso, contadores, modo y «Practicar aquí».
class IslandSheet extends ConsumerStatefulWidget {
  const new({required this.island, required this.onPractice, super.key});

  final Island island;
  final void Function(AnswerMode) onPractice;

  @override
  ConsumerState<IslandSheet> createState() => _IslandSheetState();
}

class _IslandSheetState extends ConsumerState<IslandSheet> {
  late AnswerMode _mode = ref.read(prefsProvider).lastMode;

  @override
  Widget build(BuildContext context) {
    final i = widget.island;
    final progress = i.total == 0 ? 0.0 : i.learned / i.total;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IslandArt(
                  phase: i.phase,
                  sea: SeaStyle.forCefr(i.cefr),
                  topicIcon: i.topicIcon,
                  size: 84,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Isla ${i.lessonOrd} · ${i.topicName} · Mar ${i.cefr}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: Palette.oceanDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              '${i.learned} de ${i.total} palabras aprendidas',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 12,
                backgroundColor: const Color(0xFFEFE3C4),
                color: Palette.sun,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _Stat('${i.due}', 'por repasar', Palette.orangeStrong),
                const SizedBox(width: 8),
                _Stat('${i.total - i.seen}', 'por descubrir', Palette.ocean),
                const SizedBox(width: 8),
                _Stat('${i.mastered}', 'dominadas', Palette.stampGreen),
              ],
            ),
            const SizedBox(height: 14),
            SegmentedButton<AnswerMode>(
              segments: const [
                ButtonSegment(
                  value: AnswerMode.voice,
                  label: Text('Voz'),
                  icon: Icon(Icons.mic),
                ),
                ButtonSegment(
                  value: AnswerMode.text,
                  label: Text('Texto'),
                  icon: Icon(Icons.keyboard),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                widget.onPractice(_mode);
              },
              child: const Text('Practicar aquí'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const new(this.value, this.label, this.color);

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Palette.muted),
          ),
        ],
      ),
    ),
  );
}
