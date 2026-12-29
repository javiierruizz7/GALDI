import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/onboarding/presentation/level_step.dart';
import 'package:galdi/features/onboarding/presentation/mic_step.dart';
import 'package:galdi/features/onboarding/presentation/nickname_step.dart';
import 'package:galdi/features/onboarding/presentation/tutorial_step.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';
import 'package:galdi/features/session/data/speech_input.dart';
import 'package:go_router/go_router.dart';

/// Primera vez: «Antes de zarpar», 4 pasos.
class OnboardingFlow extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  int _step = 0;
  bool _busy = false;

  // Paso 1
  final _nick = TextEditingController();
  bool _nickValid = false;
  NicknameStatus? _serverStatus;
  Vehicle _vehicle = Vehicle.boat;
  VehicleColor _color = VehicleColor.orange;

  // Paso 2
  String? _level;

  // Paso 3
  bool? _micAvailable;
  bool _listening = false;
  String? _micResult;

  @override
  void initState() {
    super.initState();
    unawaited(_prefill());
  }

  /// Si se recarga a medias, se recupera lo ya guardado.
  Future<void> _prefill() async {
    try {
      final p = await ref.read(profileRepositoryProvider).load();
      if (!mounted) return;
      setState(() {
        _vehicle = p.vehicle;
        _color = p.color;
        _level = p.startLevel;
        if (p.nickname != null && _nick.text.isEmpty) {
          // Ya guardado: es suyo y válido.
          _nick.text = p.nickname!;
          _nickValid = true;
        }
      });
    } on Exception {
      // Sin perfil aún: valores por defecto.
    }
  }

  @override
  void dispose() {
    _nick.dispose();
    super.dispose();
  }

  bool get _canNext => switch (_step) {
    0 => _nickValid && _serverStatus == null,
    1 => _level != null,
    _ => true,
  };

  Future<void> _next() async {
    setState(() => _busy = true);
    try {
      switch (_step) {
        case 0:
          final status = await ref
              .read(profileRepositoryProvider)
              .saveIdentity(
                nickname: _nick.text.trim(),
                vehicle: _vehicle,
                color: _color,
              );
          if (status != NicknameStatus.ok) {
            setState(() => _serverStatus = status);
            return;
          }
        case 1:
          await ref.read(profileRepositoryProvider).saveStartLevel(_level!);
          unawaited(_checkMic());
      }
      setState(() => _step++);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sin conexión, inténtalo de nuevo')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkMic() async {
    final ok = await ref.read(speechInputProvider).available;
    if (!ok) await _noMic();
    if (mounted) setState(() => _micAvailable = ok);
  }

  Future<void> _noMic() => ref.read(prefsProvider).setLastMode(AnswerMode.text);

  Future<void> _tryMic() async {
    setState(() {
      _listening = true;
      _micResult = null;
    });
    final r = await ref.read(speechInputProvider).listenOnce();
    if (!mounted) return;
    if (r is SpeechUnavailable) await _noMic();
    setState(() {
      _listening = false;
      switch (r) {
        case SpeechHeard(:final alternatives):
          final heard = alternatives.first;
          _micResult = heard.toLowerCase().contains('hello')
              ? 'He oído «$heard». ¡Perfecto!'
              : 'He oído «$heard»';
        case SpeechSilence():
          _micResult = 'No te he oído; puedes probar otra vez o seguir';
        case SpeechUnavailable():
          _micAvailable = false;
      }
    });
  }

  void _finish() {
    ref.invalidate(currentProfileProvider);
    context.go('/practice');
  }

  @override
  Widget build(BuildContext context) {
    final step = switch (_step) {
      0 => NicknameStep(
        controller: _nick,
        vehicle: _vehicle,
        color: _color,
        serverStatus: _serverStatus,
        onValidity: (ok) => setState(() {
          _nickValid = ok;
          _serverStatus = null;
        }),
        onVehicle: (v) => setState(() => _vehicle = v),
        onColor: (c) => setState(() => _color = c),
      ),
      1 => LevelStep(
        selected: _level,
        onSelect: (l) => setState(() => _level = l),
      ),
      2 => MicStep(
        available: _micAvailable,
        listening: _listening,
        result: _micResult,
        onTry: _tryMic,
      ),
      _ => TutorialStep(onDone: _finish),
    };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Antes de zarpar · ${_step + 1} de 4',
                  style: const TextStyle(
                    color: Palette.teal,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / 4,
                    minHeight: 8,
                    color: Palette.sun,
                    backgroundColor: const Color(0x22000000),
                  ),
                ),
                const SizedBox(height: 20),
                step,
                if (_step < 3) ...[
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _canNext && !_busy ? _next : null,
                    child: const Text('Siguiente'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
