import 'package:flutter/material.dart';
import 'package:galdi/core/theme/palette.dart';

const micUnavailableText =
    'Tu navegador no permite usar el micrófono: responderás escribiendo.';

/// Paso 3: para qué sirve el micrófono y una prueba «Di hello».
class MicStep extends StatelessWidget {
  const new({
    required this.available,
    required this.listening,
    required this.result,
    required this.onTry,
    super.key,
  });

  /// null mientras se comprueba.
  final bool? available;
  final bool listening;
  final String? result;
  final VoidCallback onTry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'Responde hablando',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
      ),
      const SizedBox(height: 8),
      const Text(
        'En cada postal dirás la palabra en inglés. El navegador te pedirá '
        'permiso para usar el micrófono; también puedes escribir siempre.',
      ),
      const SizedBox(height: 18),
      if (available == false)
        const Text(
          micUnavailableText,
          style: TextStyle(
            color: Palette.orangeStrong,
            fontWeight: FontWeight.w700,
          ),
        )
      else
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: listening ? Palette.sun : Palette.ocean,
            foregroundColor: listening ? Palette.oceanDark : Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          onPressed: available == null || listening ? null : onTry,
          icon: const Icon(Icons.mic),
          label: Text(listening ? 'Escuchando…' : 'Probar: di «hello»'),
        ),
      if (result != null) ...[
        const SizedBox(height: 12),
        Text(
          result!,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ],
    ],
  );
}
