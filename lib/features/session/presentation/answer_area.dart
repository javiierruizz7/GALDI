import 'package:flutter/material.dart';
import 'package:galdi/core/theme/palette.dart';

/// Respuesta por voz: botón grande «Pulsa y habla», «Escribir» y «No lo sé».
class VoiceAnswer extends StatelessWidget {
  const new({
    required this.listening,
    required this.onListen,
    required this.onWrite,
    required this.onDontKnow,
    this.notice,
    super.key,
  });

  final bool listening;
  final VoidCallback onListen;
  final VoidCallback onWrite;
  final VoidCallback onDontKnow;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notice != null) _Notice(notice!),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: listening ? Palette.sun : Palette.ocean,
            foregroundColor: listening ? Palette.oceanDark : Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          onPressed: listening ? null : onListen,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.mic, size: 26),
                  const SizedBox(width: 8),
                  Text(
                    listening ? 'Escuchando…' : 'Pulsa y habla',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              if (!listening)
                const Text(
                  'Te escucho en inglés',
                  style: TextStyle(fontSize: 12),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Palette.ocean, width: 2),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: listening ? null : onWrite,
                icon: const Icon(Icons.keyboard),
                label: const Text('Escribir'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: DontKnowButton(onPressed: onDontKnow)),
          ],
        ),
      ],
    );
  }
}

/// Respuesta escrita: campo con autofoco, «Comprobar» y «No lo sé».
class TextAnswer extends StatelessWidget {
  const new({
    required this.controller,
    required this.onSubmit,
    required this.onDontKnow,
    this.notice,
    super.key,
  });

  final TextEditingController controller;
  final VoidCallback onSubmit;
  final VoidCallback onDontKnow;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notice != null) _Notice(notice!),
        TextField(
          key: const Key('answer-field'),
          controller: controller,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
          decoration: const InputDecoration(hintText: 'En inglés…'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: onSubmit,
                child: const Text('Comprobar'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: DontKnowButton(onPressed: onDontKnow)),
          ],
        ),
      ],
    );
  }
}

class DontKnowButton extends StatelessWidget {
  const new({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      foregroundColor: Palette.muted,
      side: const BorderSide(color: Color(0xFFBFC9D4), width: 2),
      padding: const EdgeInsets.symmetric(vertical: 12),
    ),
    onPressed: onPressed,
    child: const Text('No lo sé'),
  );
}

class _Notice extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Palette.orangeStrong,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
