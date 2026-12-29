import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/features/flashcards/domain/card_progress.dart';
import 'package:galdi/features/flashcards/domain/word_register.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/game/data/game_sounds.dart';
import 'package:galdi/features/map/data/map_repository.dart';
import 'package:galdi/features/map/domain/island.dart';
import 'package:galdi/features/map/domain/world_map.dart';
import 'package:galdi/features/practice/data/practice_repository.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';
import 'package:galdi/features/session/data/session_repository.dart';
import 'package:galdi/features/session/data/speaker.dart';
import 'package:galdi/features/session/data/speech_input.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:galdi/features/session/domain/session_summary.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

Island island({
  required int id,
  String cefr = 'A1',
  String topic = 'food',
  String? name,
  int ord = 1,
  int total = 20,
  int seen = 0,
  int learned = 0,
  int mastered = 0,
  int due = 0,
  bool next = false,
  bool last = false,
}) => Island(
  lessonId: id,
  cefr: cefr,
  topicSlug: topic,
  topicName: name ?? topic,
  topicIcon: topic,
  topicOrder: 1,
  lessonOrd: ord,
  total: total,
  seen: seen,
  learned: learned,
  mastered: mastered,
  due: due,
  isNext: next,
  isLastPracticed: last,
);

class FakeMapRepository implements MapRepository {
  new([List<Island>? islands]) : islands = islands ?? [];

  List<Island> islands;
  Exception? error;
  int loads = 0;
  StreakInfo streakInfo = const StreakInfo(current: 3, practicedToday: false);
  List<DateTime> days = [];

  @override
  Future<WorldMap> load() async {
    loads++;
    if (error != null) throw error!;
    return WorldMap.fromIslands(islands);
  }

  @override
  Future<StreakInfo> streak() async => streakInfo;

  @override
  Future<List<DateTime>> practiceDays(DateTime from, DateTime to) async =>
      days.where((d) => !d.isBefore(from) && !d.isAfter(to)).toList();
}

class FakeProfileRepository implements ProfileRepository {
  Profile profile = const Profile(
    nickname: 'marinera',
    vehicle: Vehicle.boat,
    color: VehicleColor.orange,
    startLevel: 'A1',
  );
  NicknameStatus checkResult = NicknameStatus.ok;
  NicknameStatus saveResult = NicknameStatus.ok;
  final calls = <String>[];

  @override
  Future<Profile> load() async => profile;

  @override
  Future<NicknameStatus> checkNickname(String nick) async {
    calls.add('check:$nick');
    return checkResult;
  }

  @override
  Future<NicknameStatus> saveIdentity({
    required String nickname,
    required Vehicle vehicle,
    required VehicleColor color,
  }) async {
    calls.add('identity:$nickname:${vehicle.name}:${color.name}');
    if (saveResult == NicknameStatus.ok) {
      profile = profile.copyWith(
        nickname: nickname,
        vehicle: vehicle,
        color: color,
      );
    }
    return saveResult;
  }

  @override
  Future<void> saveStartLevel(String cefr) async {
    calls.add('level:$cefr');
    profile = profile.copyWith(startLevel: cefr);
  }

  @override
  Future<void> deleteAccount() async => calls.add('delete');
}

Future<Prefs> fakePrefs([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return Prefs(await SharedPreferences.getInstance());
}

/// Rutas registradas por [pumpRouted]: cada push se guarda con su `extra`.
class Navigations {
  final pushed = <(String, Object?)>[];
}

/// Monta [home] en `/` con rutas de destino que registran la navegación.
Future<Navigations> pumpRouted(
  WidgetTester tester,
  Widget home, {
  List<Override> overrides = const [],
  Size size = const Size(420, 900),
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  final nav = Navigations();
  Widget sink(String path, GoRouterState s) {
    nav.pushed.add((path, s.extra));
    return Scaffold(body: Text('ruta $path'));
  }

  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      for (final p in ['/session', '/journal', '/map', '/login', '/passport'])
        GoRoute(path: p, builder: (_, s) => sink(p, s)),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: overrides,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return nav;
}

SessionCard card(
  int id, {
  String prompt = 'palabra',
  List<String>? accepted,
  String cefr = 'A1',
  String kind = 'new',
  int? lessonId,
  List<WordRegister?>? registers,
}) => SessionCard(
  conceptId: id,
  prompt: prompt,
  accepted: accepted ?? ['word$id'],
  cefr: cefr,
  kind: kind,
  lessonId: lessonId,
  registers: registers,
  ipa: '/wɜːd/',
  exampleSource: 'Una frase.',
  exampleTarget: 'A sentence.',
);

class FakeSessionRepository implements SessionRepository {
  new({List<SessionCard>? cards}) : cards = cards ?? [];

  List<SessionCard> cards;
  Map<int, CardProgress> states = {};
  final records = <ReviewRecord>[];
  final calls = <String>[];
  SessionSummary? finished;

  /// Nº de llamadas a `record` que fallarán antes de funcionar.
  int failRecords = 0;
  int finishFailures = 0;
  int finishCalls = 0;
  void Function()? onFinish;

  /// Logros que devuelve `finish`.
  List<String> newAchievements = [];

  @override
  Future<List<SessionCard>> buildLesson(int lessonId) async {
    calls.add('lesson:$lessonId');
    return cards;
  }

  @override
  Future<List<SessionCard>> buildReview(ReviewRequest r) async {
    calls.add('review:${r.count}:${r.newLessonId}');
    return cards;
  }

  @override
  Future<List<SessionCard>> buildPractice(PracticeRequest r) async {
    final f = r.filter;
    calls.add(
      'practice:${r.count}:${f.levels.join(',')}:${f.topics.join(',')}:'
      '${f.pos.join(',')}',
    );
    return cards;
  }

  @override
  Future<Map<int, CardProgress>> loadStates(List<int> conceptIds) async =>
      states;

  @override
  Future<void> start(String sessionId, String kind, int? lessonId) async =>
      calls.add('start:$kind:$lessonId');

  @override
  Future<void> record(ReviewRecord r) async {
    if (failRecords > 0) {
      failRecords--;
      throw Exception('sin red');
    }
    records.add(r);
    calls.add('record:${r.conceptId}');
  }

  @override
  Future<List<String>> finish(String sessionId, SessionSummary s) async {
    finishCalls++;
    if (finishFailures > 0) {
      finishFailures--;
      throw Exception('sin red');
    }
    finished = s;
    calls.add('finish:$sessionId');
    onFinish?.call();
    return newAchievements;
  }
}

class FakeSpeechInput implements SpeechInput {
  new({this.isAvailable = true, List<SpeechResult>? results})
    : results = results ?? [];

  bool isAvailable;
  final List<SpeechResult> results;
  int listens = 0;
  int stops = 0;

  /// Si no es null, listenOnce espera a que se complete.
  Completer<SpeechResult>? gate;

  @override
  Future<bool> get available async => isAvailable;

  @override
  Future<SpeechResult> listenOnce({
    String localeId = 'en-US',
    Duration timeout = const Duration(seconds: 6),
  }) async {
    listens++;
    if (gate != null) return await gate!.future;
    return results.isEmpty ? const SpeechSilence() : results.removeAt(0);
  }

  @override
  Future<void> stop() async => stops++;
}

class FakeSpeaker implements Speaker {
  final spoken = <String>[];

  @override
  Future<void> speak(String text, {String lang = 'en-US'}) async =>
      spoken.add(text);
}

/// Reproductor de sonidos que solo apunta lo que suena.
class FakeSoundPlayer implements SoundPlayer {
  final played = <String>[];

  @override
  Future<void> play(String asset) async => played.add(asset);
}

/// Datos de juego en memoria.
class FakeGameRepository implements GameRepository {
  PlayerInfo playerInfo = const PlayerInfo(
    xpTotal: 0,
    xpWeek: 0,
    achievements: {},
  );
  List<RankingRow> rows = [];
  List<GoldStamp> stamps = [];
  final hiddenCalls = <bool>[];

  @override
  Future<PlayerInfo> player() async => playerInfo;

  @override
  Future<List<RankingRow>> ranking() async => rows;

  @override
  Future<List<GoldStamp>> goldStamps() async => stamps;

  @override
  Future<void> setHidden({required bool hidden}) async =>
      hiddenCalls.add(hidden);
}

/// Práctica libre y diccionario en memoria.
class FakePracticeRepository implements PracticeRepository {
  List<FilterOption> options = [];
  List<VocabEntry> words = [];
  final searches = <String>[];

  @override
  Future<List<FilterOption>> filters() async => options;

  @override
  Future<VocabPage> search(
    String query,
    PracticeFilter filter, {
    int offset = 0,
  }) async {
    searches.add('$query@$offset');
    return VocabPage(
      items: words.skip(offset).take(vocabPageSize).toList(),
      total: words.length,
    );
  }
}
