/// Fila de niveles para elegir uno (o «Todos»).
library;

import 'package:flutter/material.dart';
import 'package:galdi/core/art/level_style.dart';

class LevelPicker extends StatelessWidget {
  const new({
    required this.selected,
    required this.onSelect,
    this.levels = cefrLevels,
    this.withAll = false,
    super.key,
  });

  /// Nivel elegido; null es «Todos».
  final String? selected;
  final ValueChanged<String?> onSelect;
  final List<String> levels;
  final bool withAll;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final l in [...levels, if (withAll) null])
        ChoiceChip(
          key: Key('level-${l ?? 'all'}'),
          showCheckmark: false,
          label: Text(l ?? 'Todos'),
          labelStyle: TextStyle(
            fontWeight: FontWeight.w800,
            color: l == selected ? Colors.white : null,
          ),
          selectedColor: l == null
              ? Theme.of(context).colorScheme.primary
              : levelColor(l),
          selected: l == selected,
          onSelected: (_) => onSelect(l),
        ),
    ],
  );
}
