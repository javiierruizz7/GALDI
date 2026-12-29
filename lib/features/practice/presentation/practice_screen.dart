/// Pestaña «Tarjetas»: secciones por nivel y tema, práctica a medida con
/// filtros y diccionario.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/practice/data/practice_repository.dart';
import 'package:galdi/features/practice/domain/pos_labels.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/practice/presentation/dictionary_view.dart';
import 'package:galdi/features/practice/presentation/player_bar.dart';
import 'package:galdi/features/practice/presentation/sections_view.dart';
import 'package:galdi/features/practice/presentation/session_options.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:go_router/go_router.dart';

enum _View { sections, custom, dictionary }

String filterLabel(FilterOption o) =>
    o.kind == FilterKind.pos ? posLabels[o.value] ?? o.label : o.label;

class PracticeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  late int _count = ref.read(prefsProvider).lastCount;
  late AnswerMode _mode = ref.read(prefsProvider).lastMode;
  PracticeFilter _filter = const PracticeFilter();
  _View _view = _View.sections;
  Future<int>? _matching;

  void _toggle(FilterKind k, String value) {
    setState(() {
      _filter = _filter.toggle(k, value);
      _matching = _filter.isEmpty
          ? null
          : ref
                .read(practiceRepositoryProvider)
                .search('', _filter)
                .then((p) => p.total);
    });
  }

  Future<void> _start(PracticeFilter filter) async {
    final prefs = ref.read(prefsProvider);
    await prefs.setLastCount(_count);
    await prefs.setLastMode(_mode);
    if (!mounted) return;
    await context.push(
      '/session',
      extra: PracticeRequest(count: _count, mode: _mode, filter: filter),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.oceanDark,
        foregroundColor: Colors.white,
        title: const PlayerBar(),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_View>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: _View.sections,
                    label: Text('Secciones'),
                  ),
                  ButtonSegment(value: _View.custom, label: Text('A medida')),
                  ButtonSegment(
                    value: _View.dictionary,
                    label: Text('Diccionario'),
                  ),
                ],
                selected: {_view},
                onSelectionChanged: (s) => setState(() => _view = s.first),
              ),
            ),
          ),
          Expanded(
            child: _view == _View.sections ? const SectionsView() : _filtered(),
          ),
        ],
      ),
    );
  }

  /// Vistas que usan los filtros: «A medida» y «Diccionario».
  Widget _filtered() => switch (ref.watch(practiceFiltersProvider)) {
    AsyncData(:final value) when _view == _View.dictionary => DictionaryView(
      filter: _filter,
      filters: _groups(value),
    ),
    AsyncData(:final value) => _body(value),
    AsyncError() => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('No se ha podido cargar el vocabulario'),
          TextButton(
            onPressed: () => ref.invalidate(practiceFiltersProvider),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    ),
    _ => const Center(child: CircularProgressIndicator()),
  };

  Widget _body(List<FilterOption> options) {
    final total = options
        .where((o) => o.kind == FilterKind.level)
        .fold<int>(0, (s, o) => s + o.words);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _GeneralCard(
          total: total,
          onStart: () => _start(const PracticeFilter()),
        ),
        const SizedBox(height: 8),
        _groups(options),
        const SizedBox(height: 16),
        SessionOptions(
          count: _count,
          mode: _mode,
          onCount: (c) => setState(() => _count = c),
          onMode: (m) => setState(() => _mode = m),
        ),
        const SizedBox(height: 16),
        FutureBuilder<int>(
          key: ValueKey(_filter),
          future: _matching,
          builder: (context, snap) {
            final matching = snap.data;
            final none = matching == 0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (matching != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      none
                          ? 'No hay palabras con estos filtros'
                          : '$matching '
                                '${matching == 1 ? 'palabra' : 'palabras'} '
                                'con estos filtros',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: none ? Palette.orangeStrong : Palette.muted,
                      ),
                    ),
                  ),
                FilledButton(
                  onPressed: none ? null : () => _start(_filter),
                  child: Text('Practicar $_count'),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _groups(List<FilterOption> options) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (kind, title) in const [
        (FilterKind.topic, 'Temas'),
        (FilterKind.level, 'Nivel'),
        (FilterKind.pos, 'Tipo de palabra'),
      ])
        _group(title, kind, options.where((o) => o.kind == kind).toList()),
    ],
  );

  Widget _group(String title, FilterKind kind, List<FilterOption> options) {
    if (options.isEmpty) return const SizedBox.shrink();
    final selected = _filter.of(kind);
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
            for (final o in options)
              FilterChip(
                label: Text('${filterLabel(o)} (${o.words})'),
                selected: selected.contains(o.value),
                onSelected: (_) => _toggle(kind, o.value),
              ),
          ],
        ),
      ],
    );
  }
}

class _GeneralCard extends StatelessWidget {
  const new({required this.total, required this.onStart});

  final int total;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => Card(
    color: Palette.ocean,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(Icons.public, color: Palette.sun, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'General',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Todo el vocabulario · $total palabras',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Palette.sun,
              foregroundColor: Palette.oceanDark,
            ),
            onPressed: total == 0 ? null : onStart,
            child: const Text('Practicar todo'),
          ),
        ],
      ),
    ),
  );
}
