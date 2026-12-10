/// Una isla (lección) del mapa, tal como la devuelve `get_map`.
library;

import 'package:galdi/features/map/domain/island_phase.dart';

class Island {
  const new({
    required this.lessonId,
    required this.cefr,
    required this.topicSlug,
    required this.topicName,
    required this.topicIcon,
    required this.topicOrder,
    required this.lessonOrd,
    required this.total,
    required this.seen,
    required this.learned,
    required this.mastered,
    required this.due,
    required this.isNext,
    required this.isLastPracticed,
  });

  factory fromRow(Map<String, dynamic> r) => Island(
    lessonId: (r['lesson_id'] as num).toInt(),
    cefr: r['cefr'] as String,
    topicSlug: r['topic_slug'] as String,
    topicName: r['topic_name'] as String,
    topicIcon: r['topic_icon'] as String,
    topicOrder: (r['topic_order'] as num).toInt(),
    lessonOrd: (r['lesson_ord'] as num).toInt(),
    total: (r['total'] as num).toInt(),
    seen: (r['seen'] as num).toInt(),
    learned: (r['learned'] as num).toInt(),
    mastered: (r['mastered'] as num).toInt(),
    due: (r['due'] as num).toInt(),
    isNext: r['is_next'] as bool? ?? false,
    isLastPracticed: r['is_last_practiced'] as bool? ?? false,
  );

  final int lessonId;
  final String cefr;
  final String topicSlug;
  final String topicName;
  final String topicIcon;
  final int topicOrder;
  final int lessonOrd;
  final int total;
  final int seen;
  final int learned;
  final int mastered;
  final int due;
  final bool isNext;
  final bool isLastPracticed;

  IslandPhase get phase => islandPhaseFor(
    total: total,
    seen: seen,
    learned: learned,
    mastered: mastered,
  );

  bool get isComplete => phase == IslandPhase.city;
}
