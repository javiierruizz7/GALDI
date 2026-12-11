import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/map/domain/world_map.dart';
import 'package:galdi/features/session/domain/session_card.dart';

const _counts = [10, 20, 30, 50];
const _pos = {
  'noun': 'Sustantivos',
  'verb': 'Verbos',
  'adjective': 'Adjetivos',
  'adverb': 'Adverbios',
};

/// «Personalizar»: nº de tarjetas, niveles, temas, tipos de palabra y modo.
/// Guarda `lastCount` y `lastMode` y devuelve la petición con [onStart].
class PracticeSettingsSheet extends ConsumerStatefulWidget {
  const new({required this.map, required this.onStart, super.key});

  final WorldMap map;
  final void Function(ReviewRequest) onStart;

  @override
  ConsumerState<PracticeSettingsSheet> createState() => _State();
}

class _State extends ConsumerState<PracticeSettingsSheet> {
  late int _count = ref.read(prefsProvider).lastCount;
  late AnswerMode _mode = ref.read(prefsProvider).lastMode;
  final _levels = <String>{};
  final _topics = <String>{};
  final _posSel = <String>{};

  Widget _chips(
    String title,
    Map<String, String> options,
    Set<String> selected,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in options.entries)
              FilterChip(
                label: Text(e.value),
                selected: selected.contains(e.key),
                onSelected: (on) => setState(
                  () => on ? selected.add(e.key) : selected.remove(e.key),
                ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final topics = <String, String>{
      for (final s in widget.map.seas)
        for (final a in s.archipelagos) a.topicSlug: a.topicName,
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Personalizar práctica',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tarjetas',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            SegmentedButton<int>(
              segments: [
                for (final c in _counts)
                  ButtonSegment(value: c, label: Text('$c')),
              ],
              selected: {if (_counts.contains(_count)) _count else 20},
              onSelectionChanged: (s) => setState(() => _count = s.first),
            ),
            _chips('Niveles', {
              for (final s in widget.map.seas) s.cefr: s.cefr,
            }, _levels),
            _chips('Temas', topics, _topics),
            _chips('Tipo de palabra', _pos, _posSel),
            const SizedBox(height: 12),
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
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                final prefs = ref.read(prefsProvider);
                await prefs.setLastCount(_count);
                await prefs.setLastMode(_mode);
                if (!context.mounted) return;
                Navigator.of(context).pop();
                final filtered =
                    _levels.isNotEmpty ||
                    _topics.isNotEmpty ||
                    _posSel.isNotEmpty;
                widget.onStart(
                  ReviewRequest(
                    count: _count,
                    mode: _mode,
                    levels: _levels.toList(),
                    topics: _topics.toList(),
                    pos: _posSel.toList(),
                    // Con filtros, las nuevas salen de ellos (por frecuencia):
                    // la isla sugerida puede ser de otro tema o nivel.
                    newLessonId: filtered ? null : widget.map.next?.lessonId,
                  ),
                );
              },
              child: const Text('Empezar'),
            ),
          ],
        ),
      ),
    );
  }
}
