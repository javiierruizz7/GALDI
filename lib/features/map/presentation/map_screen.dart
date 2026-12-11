import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/art/vehicle_art.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/game/presentation/level_badge.dart';
import 'package:galdi/features/map/data/map_repository.dart';
import 'package:galdi/features/map/domain/world_map.dart';
import 'package:galdi/features/map/presentation/compass_sheet.dart';
import 'package:galdi/features/map/presentation/island_sheet.dart';
import 'package:galdi/features/map/presentation/practice_settings_sheet.dart';
import 'package:galdi/features/map/presentation/sea_section.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:go_router/go_router.dart';

/// Pantalla de inicio: el mapa de mares, archipiélagos e islas.
class MapScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _islandKeys = <int, GlobalKey>{};
  final _seaKeys = <String, GlobalKey>{};
  bool _scrolled = false;

  GlobalKey _islandKey(int id) => _islandKeys.putIfAbsent(id, GlobalKey.new);
  GlobalKey _seaKey(String cefr) => _seaKeys.putIfAbsent(cefr, GlobalKey.new);

  void _reveal(GlobalKey? key) {
    final ctx = key?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.3,
      duration: const Duration(milliseconds: 300),
    );
  }

  void _revealDestination(WorldMap map) {
    final target = map.next ?? map.lastPracticed;
    if (target != null) _reveal(_islandKeys[target.lessonId]);
  }

  void _startReview(WorldMap map) {
    final prefs = ref.read(prefsProvider);
    unawaited(
      context.push(
        '/session',
        extra: ReviewRequest(
          count: prefs.lastCount,
          mode: prefs.lastMode,
          newLessonId: map.next?.lessonId,
        ),
      ),
    );
  }

  void _customize(WorldMap map) {
    final router = GoRouter.of(context);
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => PracticeSettingsSheet(
          map: map,
          onStart: (r) => router.push('/session', extra: r),
        ),
      ),
    );
  }

  void _compass(WorldMap map) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => CompassSheet(
          map: map,
          onSea: (cefr) => _reveal(_seaKeys[cefr]),
          onDestination: () => _revealDestination(map),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(worldMapProvider);
    return Scaffold(
      backgroundColor: Palette.ocean,
      body: SafeArea(
        child: Column(
          children: [
            const _TopBar(),
            Expanded(
              child: async.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: Palette.sun),
                ),
                error: (_, _) => _Message(
                  text: 'No se ha podido cargar el mapa.',
                  action: 'Reintentar',
                  onAction: () => ref.invalidate(worldMapProvider),
                ),
                data: (map) {
                  if (map.isEmpty) {
                    return const _Message(text: 'Aún no hay islas');
                  }
                  if (!_scrolled) {
                    _scrolled = true;
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _revealDestination(map),
                    );
                  }
                  return _MapBody(
                    map: map,
                    seaKey: _seaKey,
                    islandKey: _islandKey,
                    onCompass: () => _compass(map),
                    onPractice: () => _startReview(map),
                    onCustomize: () => _customize(map),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapBody extends ConsumerWidget {
  const new({
    required this.map,
    required this.seaKey,
    required this.islandKey,
    required this.onCompass,
    required this.onPractice,
    required this.onCustomize,
  });

  final WorldMap map;
  final GlobalKey Function(String) seaKey;
  final GlobalKey Function(int) islandKey;
  final VoidCallback onCompass;
  final VoidCallback onPractice;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).value;
    final prefs = ref.watch(prefsProvider);
    final mode = prefs.lastMode == AnswerMode.voice ? 'voz' : 'texto';
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 120),
          child: Column(
            children: [
              for (final sea in map.seas)
                SeaSection(
                  key: seaKey(sea.cefr),
                  sea: sea,
                  islandKey: islandKey,
                  profile: profile,
                  onTapIsland: (i) => showIslandSheet(context, i),
                ),
            ],
          ),
        ),
        Positioned(
          right: 14,
          top: 12,
          child: FloatingActionButton.small(
            key: const Key('compass-button'),
            heroTag: 'compass',
            backgroundColor: Colors.white,
            foregroundColor: Palette.ocean,
            onPressed: onCompass,
            tooltip: 'Brújula',
            child: const Icon(Icons.explore),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 14,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('practice-button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.sun,
                    foregroundColor: Palette.oceanDark,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: onPractice,
                  onLongPress: onCustomize,
                  child: Column(
                    children: [
                      const Text(
                        'Practicar',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'repaso del día · ${prefs.lastCount} · $mode',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: onCustomize,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Personalizar'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Vehículo + @nick y racha.
class _TopBar extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).value;
    final streak = ref.watch(streakProvider).value;
    final player = ref.watch(playerProvider).value;
    return Container(
      color: Palette.oceanDark,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          if (profile != null) ...[
            VehicleArt(
              vehicle: profile.vehicle,
              color: profile.color,
              size: 30,
            ),
            const SizedBox(width: 8),
            Text(
              '@${profile.nickname ?? ''}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          const Spacer(),
          if (player != null) ...[
            LevelBadge(xp: player.xpTotal),
            const SizedBox(width: 10),
          ],
          if (streak != null)
            _Pill(
              icon: Icons.local_fire_department,
              value: '${streak.current}',
              color: streak.practicedToday ? Palette.sun : Colors.white54,
              tooltip: 'Racha',
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const new({
    required this.icon,
    required this.value,
    required this.color,
    required this.tooltip,
  });

  final IconData icon;
  final String value;
  final Color color;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Message extends StatelessWidget {
  const new({required this.text, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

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
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          if (action != null) ...[
            const SizedBox(height: 12),
            FilledButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}
