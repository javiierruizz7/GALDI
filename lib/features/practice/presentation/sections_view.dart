/// Secciones de tarjetas: repaso del día y, para cada nivel, sus temas y tipos
/// de palabra con el progreso de cada uno.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/art/level_style.dart';
import 'package:galdi/core/art/section_icons.dart';
import 'package:galdi/core/level_picker.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/practice/domain/pos_labels.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/practice/presentation/session_options.dart';
import 'package:galdi/features/progress/data/progress_repository.dart';
import 'package:galdi/features/progress/domain/section_progress.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:go_router/go_router.dart';

String _sectionLabel(SectionProgress s) =>
    s.kind == FilterKind.pos ? posLabels[s.value] ?? s.label : s.label;

class SectionsView extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SectionsView> createState() => _SectionsViewState();
}

class _SectionsViewState extends ConsumerState<SectionsView> {
  /// Nivel elegido a mano (null dentro = «Todos»); hasta entonces, el del
  /// usuario.
  ({String? level})? _picked;

  void _review() {
    final prefs = ref.read(prefsProvider);
    unawaited(
      context.push(
        '/session',
        extra: ReviewRequest(count: prefs.lastCount, mode: prefs.lastMode),
      ),
    );
  }

  void _open(SectionProgress s) {
    final router = GoRouter.of(context);
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => _SectionSheet(
          section: s,
          onStart: (r) => router.push('/session', extra: r),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(sectionsProvider);
    final sections = async.value;
    final current = ref.watch(currentLevelProvider);
    if (sections == null && async.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No se han podido cargar las secciones'),
            TextButton(
              onPressed: () => ref.invalidate(sectionsProvider),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }
    if (sections == null || current == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (sections.levels.isEmpty) {
      return const Center(child: Text('Aún no hay vocabulario'));
    }
    final levels = [for (final l in sections.levels) l.value];
    final picked = _picked;
    final level = picked == null
        ? (levels.contains(current) ? current : levels.last)
        : picked.level;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _ReviewCard(due: sections.due, onStart: _review),
        const SizedBox(height: 16),
        LevelPicker(
          selected: level,
          levels: levels,
          withAll: true,
          onSelect: (l) => setState(() => _picked = (level: l)),
        ),
        for (final (kind, title) in const [
          (FilterKind.topic, 'Por tema'),
          (FilterKind.pos, 'Por tipo de palabra'),
        ])
          if (sections.of(kind, level) case final rows
              when rows.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 6),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            for (final s in rows)
              _SectionTile(section: s, onTap: () => _open(s)),
          ],
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const new({required this.due, required this.onStart});

  final int due;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => Card(
    color: Palette.ocean,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Repaso del día',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(switch (due) {
                  0 => 'Nada pendiente: toca aprender palabras nuevas',
                  1 => '1 palabra por repasar',
                  _ => '$due palabras por repasar',
                }, style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Palette.sun,
              foregroundColor: Palette.oceanDark,
            ),
            onPressed: onStart,
            child: const Text('Empezar'),
          ),
        ],
      ),
    ),
  );
}

class _SectionTile extends StatelessWidget {
  const new({required this.section, required this.onTap});

  final SectionProgress section;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = section;
    final color = s.cefr == null ? Palette.ocean : levelColor(s.cefr!);
    return Card(
      key: Key('section-${s.value}'),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color,
          child: Icon(sectionIcon(s.value), color: Colors.white),
        ),
        title: Text(
          _sectionLabel(s),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${s.learned} de ${s.total} aprendidas'),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: s.total == 0 ? 0 : s.learned / s.total,
                minHeight: 6,
                color: Palette.sun,
                backgroundColor: const Color(0x1A808080),
              ),
            ),
          ],
        ),
        trailing: s.due == 0
            ? const Icon(Icons.chevron_right)
            : Badge(
                label: Text('${s.due}'),
                backgroundColor: Palette.orangeStrong,
              ),
      ),
    );
  }
}

/// Ficha de una sección: cifras, opciones y «Practicar».
class _SectionSheet extends ConsumerStatefulWidget {
  const new({required this.section, required this.onStart});

  final SectionProgress section;
  final void Function(PracticeRequest) onStart;

  @override
  ConsumerState<_SectionSheet> createState() => _SectionSheetState();
}

class _SectionSheetState extends ConsumerState<_SectionSheet> {
  late int _count = ref.read(prefsProvider).lastCount;
  late AnswerMode _mode = ref.read(prefsProvider).lastMode;

  Future<void> _start() async {
    final s = widget.section;
    final prefs = ref.read(prefsProvider);
    await prefs.setLastCount(_count);
    await prefs.setLastMode(_mode);
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onStart(
      PracticeRequest(
        count: _count,
        mode: _mode,
        filter: PracticeFilter(
          levels: {?s.cefr},
          topics: {if (s.kind == FilterKind.topic) s.value},
          pos: {if (s.kind == FilterKind.pos) s.value},
        ),
        section: SessionSection(value: s.value, label: _sectionLabel(s)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.section;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${_sectionLabel(s)} · ${s.cefr ?? 'todos los niveles'}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Figure(s.total - s.seen, 'nuevas'),
                _Figure(s.due, 'por repasar'),
                _Figure(s.learned, 'aprendidas'),
                _Figure(s.mastered, 'dominadas'),
              ],
            ),
            const SizedBox(height: 16),
            SessionOptions(
              count: _count,
              mode: _mode,
              onCount: (c) => setState(() => _count = c),
              onMode: (m) => setState(() => _mode = m),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _start, child: const Text('Practicar')),
          ],
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const new(this.value, this.label);

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    ),
  );
}
