/// Ranking semanal: @nick, vehículo y XP de la semana (lunes a domingo).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/art/vehicle_art.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/game/data/game_repository.dart';

const _months = [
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

/// «Semana del 7 al 13 de diciembre» (o «del 28 de diciembre al 3 de
/// enero» si cambia de mes).
String weekLabel(DateTime now) {
  final day = DateTime(now.year, now.month, now.day);
  final monday = day.subtract(Duration(days: day.weekday - 1));
  final sunday = monday.add(const Duration(days: 6));
  final end = '${sunday.day} de ${_months[sunday.month - 1]}';
  return monday.month == sunday.month
      ? 'Semana del ${monday.day} al $end'
      : 'Semana del ${monday.day} de ${_months[monday.month - 1]} al $end';
}

/// «Quedan N días» hasta el domingo incluido; el domingo, «Último día».
String daysLeftLabel(DateTime now) {
  final left = 8 - now.weekday;
  return left == 1 ? 'Último día' : 'Quedan $left días';
}

class RankingScreen extends ConsumerWidget {
  const new({this.now = DateTime.now, super.key});

  final DateTime Function() now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = now();
    final rows = ref.watch(rankingProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Ranking')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(rankingProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              weekLabel(today),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Palette.oceanDark,
              ),
            ),
            Text(
              daysLeftLabel(today),
              style: const TextStyle(color: Palette.muted),
            ),
            const SizedBox(height: 12),
            ...switch (rows) {
              AsyncData(:final value) => _rows(value),
              AsyncError() => [
                const Text('No se ha podido cargar el ranking'),
                TextButton(
                  onPressed: () => ref.invalidate(rankingProvider),
                  child: const Text('Reintentar'),
                ),
              ],
              _ => [const Center(child: CircularProgressIndicator())],
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _rows(List<RankingRow> rows) {
    if (rows.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Text(
            'Aún nadie ha navegado esta semana',
            textAlign: TextAlign.center,
            style: TextStyle(color: Palette.muted),
          ),
        ),
      ];
    }
    return [
      if (rows.any((r) => r.isMe && r.hidden))
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Estás oculto: los demás no te ven',
            style: TextStyle(color: Palette.orangeStrong),
          ),
        ),
      for (final r in rows)
        Card(
          key: r.isMe ? const Key('rank-me') : null,
          color: r.isMe ? Palette.sand : null,
          child: ListTile(
            leading: SizedBox(
              width: 76,
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${r.rank}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  VehicleArt(vehicle: r.vehicle, color: r.color, size: 40),
                ],
              ),
            ),
            title: Text(
              '@${r.nickname}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            trailing: Text(
              '${r.xp} XP',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: Palette.oceanDark,
              ),
            ),
          ),
        ),
    ];
  }
}
