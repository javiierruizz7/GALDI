/// Carga las estructuras de un nivel, incluidas con la app.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:galdi/features/structures/domain/structure.dart';

final FutureProviderFamily<List<StructureGroup>, String> structuresProvider =
    FutureProvider.family<List<StructureGroup>, String>(
      (ref, cefr) async => parseStructures(
        await rootBundle.loadString(
          'assets/structures/${cefr.toLowerCase()}.txt',
        ),
      ),
    );
