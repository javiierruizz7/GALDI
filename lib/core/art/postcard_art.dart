/// Franja de la postal: color del nivel e icono del tema.
library;

import 'package:flutter/material.dart';
import 'package:galdi/core/art/level_style.dart';
import 'package:galdi/core/art/section_icons.dart';
import 'package:galdi/core/theme/palette.dart';

class PostcardHeader extends StatelessWidget {
  const new({required this.cefr, this.section, super.key});

  final String cefr;

  /// Tema o tipo de palabra de la sesión, si es una sección concreta.
  final String? section;

  @override
  Widget build(BuildContext context) => Container(
    height: 84,
    color: levelColor(cefr),
    alignment: Alignment.center,
    child: Icon(sectionIcon(section), size: 46, color: Palette.sun),
  );
}
