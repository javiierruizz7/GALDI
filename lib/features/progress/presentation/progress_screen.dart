import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/art/level_style.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/progress/data/progress_repository.dart';

const _monthNames = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Palabras aprendidas por nivel, calendario de días practicados y racha.
class ProgressScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  late DateTime _month;
  late DateTime _current;
  Future<List<DateTime>>? _days;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _current = DateTime(now.year, now.month);
    _show(_current);
  }

  void _show(DateTime month) {
    _month = month;
    final last = DateTime(month.year, month.month + 1, 0);
    _days = ref.read(progressRepositoryProvider).practiceDays(month, last);
  }

  @override
  Widget build(BuildContext context) {
    final sections = ref.watch(sectionsProvider).value;
    final streak = ref.watch(streakProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Progreso')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (streak != null)
            Text(
              '🔥 ${streak.current} ${streak.current == 1 ? 'día' : 'días'}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Palette.orangeStrong,
              ),
            ),
          const SizedBox(height: 16),
          const Text(
            'Palabras aprendidas',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          if (sections != null)
            for (final level in sections.levels)
              Padding(
                key: Key('level-bar-${level.value}'),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 64,
                      child: Text(
                        'Nivel ${level.value}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: level.total == 0
                              ? 0
                              : level.learned / level.total,
                          minHeight: 14,
                          color: levelColor(level.value),
                          backgroundColor: const Color(0x1A000000),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('${level.learned} / ${level.total}'),
                  ],
                ),
              ),
          const SizedBox(height: 24),
          Row(
            children: [
              IconButton(
                tooltip: 'Mes anterior',
                onPressed: () => setState(
                  () => _show(DateTime(_month.year, _month.month - 1)),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${_monthNames[_month.month - 1]} de ${_month.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Mes siguiente',
                onPressed: _month == _current
                    ? null
                    : () => setState(
                        () => _show(DateTime(_month.year, _month.month + 1)),
                      ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          FutureBuilder<List<DateTime>>(
            future: _days,
            builder: (context, snap) => _Calendar(
              month: _month,
              practiced: {
                for (final d in snap.data ?? const <DateTime>[])
                  if (d.year == _month.year && d.month == _month.month) d.day,
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Calendar extends StatelessWidget {
  const new({required this.month, required this.practiced});

  final DateTime month;
  final Set<int> practiced;

  @override
  Widget build(BuildContext context) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = DateTime(month.year, month.month).weekday - 1; // lunes = 0
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final w in const ['L', 'M', 'X', 'J', 'V', 'S', 'D'])
          Center(
            child: Text(
              w,
              style: const TextStyle(
                color: Palette.muted,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        for (var i = 0; i < offset; i++) const SizedBox.shrink(),
        for (var d = 1; d <= days; d++)
          Center(
            child: practiced.contains(d)
                ? Container(
                    key: Key('practiced-$d'),
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Palette.sun,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$d',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Palette.oceanDark,
                      ),
                    ),
                  )
                : Text('$d'),
          ),
      ],
    );
  }
}
