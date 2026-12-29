/// Diccionario: todo el vocabulario con buscador, filtros y estado de cada
/// palabra. Al tocar una palabra se abre su ficha.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/practice/data/practice_repository.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/session/data/speaker.dart';

String statusLabel(WordStatus s) => switch (s) {
  WordStatus.isNew => 'Nueva',
  WordStatus.learning => 'Aprendiendo',
  WordStatus.learned => 'Aprendida',
  WordStatus.mastered => 'Dominada',
};

Color _statusColor(WordStatus s) => switch (s) {
  WordStatus.isNew => Palette.muted,
  WordStatus.learning => Palette.orangeStrong,
  WordStatus.learned => Palette.stampGreen,
  WordStatus.mastered => const Color(0xFFB08A00),
};

class DictionaryView extends ConsumerStatefulWidget {
  const new({required this.filter, required this.filters, super.key});

  final PracticeFilter filter;

  /// Chips de filtros (compartidos con la vista de práctica).
  final Widget filters;

  @override
  ConsumerState<DictionaryView> createState() => _DictionaryViewState();
}

class _DictionaryViewState extends ConsumerState<DictionaryView> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<VocabEntry> _items = [];
  int _total = 0;
  bool _loading = false;
  bool _failed = false;

  /// Evita pintar respuestas viejas si llega antes una búsqueda más nueva.
  int _request = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(DictionaryView old) {
    super.didUpdateWidget(old);
    if (old.filter != widget.filter) unawaited(_load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    final id = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await ref
          .read(practiceRepositoryProvider)
          .search(
            _search.text,
            widget.filter,
            offset: more ? _items.length : 0,
          );
      if (!mounted || id != _request) return;
      setState(() {
        _items = more ? [..._items, ...page.items] : page.items;
        _total = page.total;
        _loading = false;
      });
    } on Exception {
      if (!mounted || id != _request) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _onQuery(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      TextField(
        key: const Key('vocab-search'),
        controller: _search,
        onChanged: _onQuery,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Busca en español o en inglés',
        ),
      ),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text('Filtros'),
        children: [widget.filters],
      ),
      if (_failed)
        TextButton(
          onPressed: _load,
          child: const Text('No se ha podido cargar · Reintentar'),
        )
      else
        Text(
          '$_total ${_total == 1 ? 'palabra' : 'palabras'}',
          style: const TextStyle(color: Palette.muted),
        ),
      for (final w in _items)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            w.prompt,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(w.answer),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(w.cefr, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(
                statusLabel(w.status),
                style: TextStyle(fontSize: 12, color: _statusColor(w.status)),
              ),
            ],
          ),
          onTap: () => _showWord(w),
        ),
      if (_loading)
        const Padding(
          padding: EdgeInsets.all(12),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (_items.length < _total)
        TextButton(
          onPressed: () => _load(more: true),
          child: const Text('Cargar más'),
        ),
    ],
  );

  Future<void> _showWord(VocabEntry w) => showModalBottomSheet<void>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${w.cefr} · ${statusLabel(w.status)}',
              style: const TextStyle(color: Palette.muted),
            ),
            Text(
              w.prompt,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              w.answer,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Palette.ocean,
              ),
            ),
            if (w.ipa != null) Text(w.ipa!),
            if (w.register case final r?) Text('Registro: ${r.label}'),
            if (w.exampleTarget != null) ...[
              const SizedBox(height: 10),
              Text(
                w.exampleTarget!,
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              if (w.exampleSource != null)
                Text(
                  w.exampleSource!,
                  style: const TextStyle(color: Palette.muted),
                ),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => ref.read(speakerProvider).speak(w.answer),
              icon: const Icon(Icons.volume_up),
              label: const Text('Escuchar'),
            ),
          ],
        ),
      ),
    ),
  );
}
