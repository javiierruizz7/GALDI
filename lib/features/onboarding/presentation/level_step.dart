import 'package:flutter/material.dart';
import 'package:galdi/core/art/sea_style.dart';
import 'package:galdi/core/theme/palette.dart';

const levelDescriptions = {
  'A1': 'Primeras palabras',
  'A2': 'Lo cotidiano',
  'B1': 'Te defiendes',
  'B2': 'Con soltura',
  'C1': 'Avanzado',
};

/// Paso 2: mar (nivel) de salida.
class LevelStep extends StatelessWidget {
  const new({required this.selected, required this.onSelect, super.key});

  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Padding(
        padding: EdgeInsets.only(bottom: 14),
        child: Text(
          '¿Desde qué mar empiezas?',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
      ),
      for (final e in levelDescriptions.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            onTap: () => onSelect(e.key),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: selected == e.key ? Palette.sun : Colors.black12,
                width: selected == e.key ? 3 : 1,
              ),
            ),
            leading: CircleAvatar(
              backgroundColor: SeaStyle.forCefr(e.key).water,
              child: Text(
                e.key,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
            title: Text(
              'Mar ${e.key}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              '${e.value} · paisaje ${SeaStyle.forCefr(e.key).landscape}',
            ),
          ),
        ),
    ],
  );
}
