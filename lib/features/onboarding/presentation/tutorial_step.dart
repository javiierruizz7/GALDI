import 'package:flutter/material.dart';
import 'package:galdi/core/art/island_art.dart';
import 'package:galdi/core/art/sea_style.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/map/domain/island_phase.dart';
import 'package:galdi/features/session/presentation/postcard.dart';

/// Paso 4: tres páginas (mapa, postal, sellos) con «Saltar».
class TutorialStep extends StatefulWidget {
  const new({required this.onDone, super.key});

  final VoidCallback onDone;

  @override
  State<TutorialStep> createState() => _TutorialStepState();
}

class _TutorialStepState extends State<TutorialStep> {
  final _pages = PageController();
  int _page = 0;

  static final _content = <(Widget, String, String)>[
    (
      IslandArt(
        phase: IslandPhase.houses,
        sea: SeaStyle.forCefr('A1'),
        topicIcon: 'food',
      ),
      'El mapa',
      'Cada mar es un nivel; cada archipiélago, un tema; cada isla, unas 20 '
          'palabras. Cuanto más aprendes, más crece la isla.',
    ),
    (
      const Icon(Icons.mail_outline, size: 90, color: Palette.ocean),
      'La postal',
      'Verás la palabra en español: dila en inglés. Si fallas, volverá unas '
          'tarjetas después para que lo intentes otra vez.',
    ),
    (
      const GoodStamp(),
      'Los sellos',
      'Cada acierto sella la postal. Al acabar, tu diario de viaje resume '
          'el día y suma a tu racha.',
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _content.length - 1;
    return Column(
      children: [
        SizedBox(
          height: 360,
          child: PageView(
            controller: _pages,
            onPageChanged: (p) => setState(() => _page = p),
            children: [
              for (final (art, title, text) in _content)
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: 140, child: Center(child: art)),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(text, textAlign: TextAlign.center),
                  ],
                ),
            ],
          ),
        ),
        Row(
          children: [
            TextButton(onPressed: widget.onDone, child: const Text('Saltar')),
            const Spacer(),
            FilledButton(
              onPressed: last
                  ? widget.onDone
                  : () => _pages.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    ),
              child: Text(last ? '¡A navegar!' : 'Siguiente'),
            ),
          ],
        ),
      ],
    );
  }
}
