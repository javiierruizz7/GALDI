/// Cuántas tarjetas y cómo responder: voz o texto.
library;

import 'package:flutter/material.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';

const _counts = [10, 20, 30, 50];

class SessionOptions extends StatelessWidget {
  const new({
    required this.count,
    required this.mode,
    required this.onCount,
    required this.onMode,
    super.key,
  });

  final int count;
  final AnswerMode mode;
  final ValueChanged<int> onCount;
  final ValueChanged<AnswerMode> onMode;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'Número de tarjetas',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 6),
      SegmentedButton<int>(
        segments: [
          for (final c in _counts) ButtonSegment(value: c, label: Text('$c')),
        ],
        selected: {if (_counts.contains(count)) count else 20},
        onSelectionChanged: (s) => onCount(s.first),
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
        selected: {mode},
        onSelectionChanged: (s) => onMode(s.first),
      ),
    ],
  );
}
