/// Pestaña «Estructuras»: gramática por nivel, solo para consultar.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/art/level_style.dart';
import 'package:galdi/core/level_picker.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/progress/data/progress_repository.dart';
import 'package:galdi/features/session/data/speaker.dart';
import 'package:galdi/features/structures/data/structures_repository.dart';
import 'package:galdi/features/structures/domain/structure.dart';

class StructuresScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<StructuresScreen> createState() => _StructuresScreenState();
}

class _StructuresScreenState extends ConsumerState<StructuresScreen> {
  /// Nivel elegido a mano; hasta entonces, el del usuario.
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(currentLevelProvider);
    if (_picked == null && current == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final level =
        _picked ?? (cefrLevels.contains(current) ? current! : cefrLevels.last);
    final groups = ref.watch(structuresProvider(level));
    return Scaffold(
      appBar: AppBar(title: const Text('Estructuras')),
      body: ListView(
        key: PageStorageKey(level),
        padding: const EdgeInsets.all(16),
        children: [
          LevelPicker(
            selected: level,
            onSelect: (l) => setState(() => _picked = l),
          ),
          const SizedBox(height: 8),
          const Text(
            'Cómo se construyen las frases. Toca una estructura para ver la '
            'explicación y sus ejemplos.',
            style: TextStyle(color: Palette.muted),
          ),
          ...switch (groups) {
            AsyncData(:final value) => [
              for (final g in value) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 18, bottom: 4),
                  child: Text(
                    g.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                for (final s in g.structures)
                  _StructureCard(
                    key: PageStorageKey('$level-${s.title}'),
                    structure: s,
                    color: levelColor(level),
                  ),
              ],
            ],
            AsyncError() => [
              const SizedBox(height: 24),
              const Text(
                'No se han podido cargar las estructuras',
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: () => ref.invalidate(structuresProvider(level)),
                child: const Text('Reintentar'),
              ),
            ],
            _ => const [
              Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          },
        ],
      ),
    );
  }
}

class _StructureCard extends ConsumerWidget {
  const new({required this.structure, required this.color, super.key});

  final Structure structure;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = structure;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        title: Text(
          s.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(s.pattern),
        childrenPadding: const EdgeInsets.fromLTRB(16, 8, 8, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.explanation),
          const SizedBox(height: 8),
          for (final e in s.examples)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.only(left: 10),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: color, width: 3)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.english,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          e.spanish,
                          style: const TextStyle(color: Palette.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Escuchar',
                    onPressed: () => ref.read(speakerProvider).speak(e.english),
                    icon: const Icon(Icons.volume_up),
                  ),
                ],
              ),
            ),
          if (s.warning case final w?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber,
                    color: Palette.orangeStrong,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(w)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
