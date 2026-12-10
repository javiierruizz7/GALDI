/// Cliente de Supabase. Los repositorios de cada función declaran su provider
/// junto a su implementación y se sobreescriben en los tests.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Idiomas del curso en el Plan 3a.
const kSourceLang = 'es';
const kTargetLang = 'en';
