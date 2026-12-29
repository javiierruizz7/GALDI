/// Logros como pasaporte: un sello por logro y la colección de sellos de
/// oro (palabras dominadas).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/game/domain/achievements.dart';

const _gold = Color(0xFFE0B000);

class PassportScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final stamps = ref.watch(goldStampsProvider);
    final earned = player.value?.achievements ?? const <String>{};
    return Scaffold(
      appBar: AppBar(title: const Text('Pasaporte')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (player.hasError)
            const Text('No se han podido cargar tus logros')
          else
            Text(
              '${earned.length} de ${achievements.length} sellos',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Palette.oceanDark,
              ),
            ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.78,
            children: [
              for (final a in achievements)
                _Stamp(achievement: a, earned: earned.contains(a.code)),
            ],
          ),
          const SizedBox(height: 24),
          ...switch (stamps) {
            AsyncData(:final value) => [
              Text(
                '${value.length} '
                '${value.length == 1 ? 'sello' : 'sellos'} de oro',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Palette.oceanDark,
                ),
              ),
              if (value.isEmpty)
                const Text(
                  'Cuando dominas una palabra (la recuerdas tres semanas o '
                  'más) gana un sello de oro.',
                  style: TextStyle(color: Palette.muted),
                ),
              for (final g in value)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.workspace_premium, color: _gold),
                  title: Text('${g.prompt} → ${g.answer}'),
                  trailing: g.cefr == null ? null : Text(g.cefr!),
                ),
            ],
            AsyncError() => [const Text('No se han podido cargar los sellos')],
            _ => [const Center(child: CircularProgressIndicator())],
          },
        ],
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const new({required this.achievement, required this.earned});

  final Achievement achievement;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final color = earned ? Palette.stampGreen : Colors.grey;
    return Tooltip(
      message: achievement.description,
      child: Container(
        key: Key('${earned ? 'stamp' : 'pending'}-${achievement.code}'),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: earned ? Palette.paper : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(achievement.icon, color: color, size: 30),
            const SizedBox(height: 6),
            Text(
              achievement.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: earned ? Palette.oceanDark : Colors.grey.shade600,
              ),
            ),
            Text(
              achievement.description,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
