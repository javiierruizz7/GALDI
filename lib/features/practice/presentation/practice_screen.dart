/// Pestaña «Practicar»: práctica libre sobre todo el vocabulario («General»)
/// o filtrado por tema, nivel y tipo de palabra.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/practice/data/practice_repository.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/practice/presentation/dictionary_view.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:go_router/go_router.dart';

const _counts = [10, 20, 30, 50];

/// Nombre en español de cada tipo de palabra.
const posLabels = {
  'noun': 'Sustantivos',
  'verb': 'Verbos',
  'adjective': 'Adjetivos',
  'adverb': 'Adverbios',
  'phrase': 'Expresiones e idioms',
  'preposition': 'Preposiciones',
  'pronoun': 'Pronombres',
  'conjunction': 'Conjunciones',
  'determiner': 'Determinantes',
  'interjection': 'Interjecciones',
  'number': 'Números',
};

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
  bool _dictionary = false;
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
    final options = ref.watch(practiceFiltersProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Practicar'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Practicar'),
                  icon: Icon(Icons.play_arrow),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Diccionario'),
                  icon: Icon(Icons.menu_book),
                ),
              ],
              selected: {_dictionary},
              onSelectionChanged: (s) => setState(() => _dictionary = s.first),
            ),
          ),
        ),
      ),
      body: switch (options) {
        AsyncData(:final value) when _dictionary => DictionaryView(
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
      },
    );
  }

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
        const Text('Tarjetas', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        SegmentedButton<int>(
          segments: [
            for (final c in _counts) ButtonSegment(value: c, label: Text('$c')),
          ],
          selected: {if (_counts.contains(_count)) _count else 20},
          onSelectionChanged: (s) => setState(() => _count = s.first),
        ),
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
