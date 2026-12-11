import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/game/data/game_sounds.dart';
import 'package:galdi/features/map/data/map_repository.dart';
import 'package:galdi/features/map/domain/island.dart';
import 'package:galdi/features/session/data/session_repository.dart';
import 'package:galdi/features/session/data/speaker.dart';
import 'package:galdi/features/session/data/speech_input.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:galdi/features/session/domain/session_engine.dart';
import 'package:galdi/features/session/domain/session_summary.dart';
import 'package:galdi/features/session/presentation/answer_area.dart';
import 'package:galdi/features/session/presentation/postcard.dart';
import 'package:galdi/features/session/presentation/reveal_panel.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

const _noVoice = 'Tu navegador no permite hablar: responde escribiendo';

/// Una sesión de tarjetas-postal.
class SessionScreen extends ConsumerStatefulWidget {
  const new({required this.request, super.key});

  final SessionRequest request;

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  SessionEngine? _engine;
  bool _empty = false;
  Object? _loadError;
  AnswerFeedback? _feedback;
  bool _voice = false;
  bool _listening = false;
  bool _saving = false;
  bool _offline = false;
  String? _notice;
  final _text = TextEditingController();

  SessionRepository get _repo => ref.read(sessionRepositoryProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  late final SpeechInput _speech = ref.read(speechInputProvider);

  @override
  void dispose() {
    // Si se sale mientras escucha, el micrófono no debe quedarse abierto.
    if (_listening) unawaited(_speech.stop());
    _text.dispose();
    super.dispose();
  }

  Future<List<SessionCard>> _cards() => switch (widget.request) {
    LessonRequest(:final island) => _repo.buildLesson(island.lessonId),
    final ReviewRequest r => _repo.buildReview(r),
    final PracticeRequest r => _repo.buildPractice(r),
    RetryRequest(:final cards) => Future.value(cards),
  };

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final cards = await _cards();
      if (cards.isEmpty) {
        if (mounted) setState(() => _empty = true);
        return;
      }
      final ids = [for (final c in cards) c.conceptId];
      final states = await _repo.loadStates(ids);
      final sessionId = const Uuid().v4();
      final r = widget.request;
      await _repo.start(
        sessionId,
        r.kind,
        r is LessonRequest ? r.island.lessonId : null,
      );
      var voice = r.mode == AnswerMode.voice;
      String? notice;
      if (voice && !await _speech.available) {
        voice = false;
        notice = _noVoice;
      }
      if (!mounted) return;
      setState(() {
        _voice = voice;
        _notice = notice;
        _engine = SessionEngine(
          cards: cards,
          states: states,
          repo: _repo,
          sessionId: sessionId,
          mode: voice ? AnswerMode.voice : AnswerMode.text,
        );
      });
    } on Exception catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  void _show(AnswerFeedback f) {
    setState(() {
      _feedback = f;
      _notice = _notice == _noVoice ? _notice : null;
    });
    unawaited(ref.read(speakerProvider).speak(f.card.answer));
    unawaited(
      ref
          .read(gameSoundsProvider)
          .play(f is Correct ? GameSound.correct : GameSound.wrong),
    );
  }

  Future<void> _listen() async {
    setState(() {
      _listening = true;
      _notice = null;
    });
    final result = await _speech.listenOnce();
    if (!mounted) return;
    setState(() => _listening = false);
    switch (result) {
      case SpeechHeard(:final alternatives):
        final f = _engine!.submitSpoken(alternatives);
        if (f is NothingHeard) {
          setState(() => _notice = 'No te he oído, prueba otra vez');
        } else {
          _show(f);
        }
      case SpeechSilence():
        setState(() => _notice = 'No te he oído, prueba otra vez');
      case SpeechUnavailable():
        _toText(notice: _noVoice);
    }
  }

  void _toText({String? notice}) {
    setState(() {
      _voice = false;
      _notice = notice;
      _engine!.mode = AnswerMode.text;
    });
  }

  void _submitText() {
    if (_text.text.trim().isEmpty) return;
    _show(_engine!.submitText(_text.text));
  }

  Future<void> _next() async {
    final e = _engine!;
    setState(() => _saving = true);
    try {
      await e.next();
    } on SessionNetworkError {
      if (mounted) {
        setState(() {
          _saving = false;
          _offline = true;
        });
      }
      return;
    }
    if (!mounted) return;
    _text.clear();
    setState(() {
      _saving = false;
      _offline = false;
      _feedback = null;
      _gainedTick++;
    });
    if (e.isFinished) {
      context.pushReplacement(
        '/journal',
        extra: FinishedSession(
          sessionId: e.sessionId,
          summary: e.summary,
          mode: widget.request.mode,
        ),
      );
    }
  }

  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Salir? Lo respondido se guarda'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Seguir'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if ((leave ?? false) && mounted) context.go('/map');
  }

  Island? _islandOf(SessionCard card) {
    final r = widget.request;
    if (r is LessonRequest) return r.island;
    final map = ref.watch(worldMapProvider).value;
    if (map == null || card.lessonId == null) return null;
    return map.islands.where((i) => i.lessonId == card.lessonId).firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final e = _engine;
    return Scaffold(
      backgroundColor: Palette.ocean,
      body: SafeArea(
        child: switch ((e, _empty, _loadError)) {
          (_, true, _) => _Centered(
            text: 'Nada que repasar ahora',
            action: 'Volver al mapa',
            onAction: () => context.go('/map'),
          ),
          (_, _, final Object _) => _Centered(
            text: 'No se ha podido preparar la sesión.',
            action: 'Reintentar',
            onAction: _load,
          ),
          (null, _, _) => const Center(
            child: CircularProgressIndicator(color: Palette.sun),
          ),
          (final SessionEngine e, _, _) => _buildCard(e),
        },
      ),
    );
  }

  /// Cambia en cada «Siguiente» para reiniciar la animación de «+N XP».
  int _gainedTick = 0;

  static const _headerStyle = TextStyle(
    color: Colors.white,
    fontWeight: FontWeight.w800,
  );

  Widget _buildCard(SessionEngine e) {
    final card = e.current;
    if (card == null) return const SizedBox.shrink();
    final f = _feedback;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Salir',
                color: Colors.white,
                onPressed: _confirmExit,
                icon: const Icon(Icons.close),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: e.total == 0 ? 0 : e.settled / e.total,
                    minHeight: 10,
                    backgroundColor: Colors.white24,
                    color: Palette.sun,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${e.settled} / ${e.total}', style: _headerStyle),
              const SizedBox(width: 4),
              Text('· ${e.xp} XP', key: const Key('xp'), style: _headerStyle),
              if (e.combo >= 2) ...[
                const SizedBox(width: 8),
                Text(
                  '🔥 x${e.combo}',
                  key: const Key('combo'),
                  style: _headerStyle.copyWith(color: Palette.sun),
                ),
              ],
            ],
          ),
        ),
        // «+N XP» que se desvanece tras confirmar cada respuesta.
        SizedBox(
          height: 22,
          child: e.lastXp == null
              ? null
              : TweenAnimationBuilder<double>(
                  key: ValueKey(_gainedTick),
                  tween: Tween(begin: 1, end: 0),
                  duration: const Duration(milliseconds: 1400),
                  builder: (_, v, child) => Opacity(opacity: v, child: child),
                  child: Text(
                    '+${e.lastXp} XP',
                    key: const Key('gained'),
                    style: _headerStyle.copyWith(color: Palette.sun),
                  ),
                ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Postcard(
                      card: card,
                      island: _islandOf(card),
                      secondChance: e.attempt == 2,
                      stamp: f is Correct || e.overridden
                          ? const GoodStamp()
                          : null,
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: f != null
                          ? RevealPanel(
                              feedback: f,
                              answerMode: _voice
                                  ? AnswerMode.voice
                                  : AnswerMode.text,
                              canOverride: e.canOverride,
                              overridden: e.overridden,
                              saving: _saving,
                              offline: _offline,
                              onSpeak: () => unawaited(
                                ref.read(speakerProvider).speak(card.answer),
                              ),
                              onOverride: () => setState(e.overrideCorrect),
                              onNext: _next,
                            )
                          : _voice
                          ? VoiceAnswer(
                              listening: _listening,
                              notice: _notice,
                              onListen: _listen,
                              onWrite: _toText,
                              onDontKnow: () => _show(e.dontKnow()),
                            )
                          : TextAnswer(
                              controller: _text,
                              notice: _notice,
                              onSubmit: _submitText,
                              onDontKnow: () => _show(e.dontKnow()),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Centered extends StatelessWidget {
  const new({required this.text, required this.action, required this.onAction});

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: onAction, child: Text(action)),
        ],
      ),
    ),
  );
}
