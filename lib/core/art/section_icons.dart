/// Icono de cada tema y tipo de palabra.
library;

import 'package:flutter/material.dart';

/// Icono de un tema (su slug) o de un tipo de palabra; genérico si no se
/// conoce.
IconData sectionIcon(String? value) => switch (value) {
  'family' => Icons.family_restroom,
  'food' => Icons.restaurant,
  'clothes' => Icons.checkroom,
  'home' => Icons.home,
  'school' => Icons.school,
  'travel' => Icons.luggage,
  'basics' => Icons.star,
  'time' => Icons.schedule,
  'body' => Icons.favorite,
  'city' => Icons.location_city,
  'nature' => Icons.park,
  'leisure' => Icons.sports_soccer,
  'feelings' => Icons.mood,
  'describing' => Icons.palette,
  'actions' => Icons.directions_run,
  'work' => Icons.work,
  'communication' => Icons.forum,
  'science' => Icons.science,
  'society' => Icons.groups,
  'ideas' => Icons.lightbulb,
  'idioms' => Icons.theater_comedy,
  'noun' => Icons.category,
  'verb' => Icons.bolt,
  'adjective' => Icons.brush,
  'adverb' => Icons.speed,
  'phrase' => Icons.format_quote,
  'preposition' => Icons.place,
  'pronoun' => Icons.person,
  'conjunction' => Icons.link,
  'determiner' => Icons.label,
  'interjection' => Icons.campaign,
  'number' => Icons.pin,
  _ => Icons.style,
};
