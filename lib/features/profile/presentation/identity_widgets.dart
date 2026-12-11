/// Controles compartidos por la primera vez y el perfil: @nick y vehículo.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/art/vehicle_art.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/game/domain/unlocks.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/profile/domain/nickname.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';

String? localNicknameMessage(NicknameCheck c) => switch (c) {
  NicknameCheck.ok => null,
  NicknameCheck.tooShort => 'Mínimo 3 caracteres',
  NicknameCheck.tooLong => 'Máximo 20 caracteres',
  NicknameCheck.invalidChars => 'Solo letras, números y _',
  NicknameCheck.reserved => 'no permitido',
};

String nicknameStatusMessage(NicknameStatus s) => switch (s) {
  NicknameStatus.ok => '✓ libre',
  NicknameStatus.taken => 'ocupado',
  NicknameStatus.invalid || NicknameStatus.reserved => 'no permitido',
  NicknameStatus.locked => 'aún no desbloqueado',
};

/// Campo `@nick` con validación local inmediata y comprobación remota tras
/// 400 ms sin escribir. [onValidity] dice si se puede guardar.
class NicknameField extends ConsumerStatefulWidget {
  const new({
    required this.controller,
    required this.onValidity,
    this.serverStatus,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<bool> onValidity;

  /// Resultado de guardar (p. ej. `taken` aunque antes estuviera libre).
  final NicknameStatus? serverStatus;

  @override
  ConsumerState<NicknameField> createState() => _NicknameFieldState();
}

class _NicknameFieldState extends ConsumerState<NicknameField> {
  Timer? _debounce;
  NicknameStatus? _remote;
  String _checked = '';

  @override
  void initState() {
    super.initState();
    // Con un nick ya escrito (perfil o recarga), se valida tras el primer
    // frame: avisar al padre durante su build no está permitido.
    if (widget.controller.text.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _changed(widget.controller.text);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _changed(String raw) {
    _debounce?.cancel();
    final nick = raw.trim();
    setState(() => _remote = null);
    final ok = validateNickname(nick) == NicknameCheck.ok;
    widget.onValidity(ok);
    if (!ok) return;
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      _checked = nick;
      final status = await ref
          .read(profileRepositoryProvider)
          .checkNickname(nick);
      if (!mounted || _checked != widget.controller.text.trim()) return;
      setState(() => _remote = status);
      widget.onValidity(status == NicknameStatus.ok);
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text.trim();
    final local = text.isEmpty
        ? null
        : localNicknameMessage(validateNickname(text));
    final status = widget.serverStatus ?? _remote;
    final message =
        local ?? (status == null ? null : nicknameStatusMessage(status));
    final good = local == null && status == NicknameStatus.ok;
    return TextField(
      key: const Key('nickname-field'),
      controller: widget.controller,
      autocorrect: false,
      enableSuggestions: false,
      maxLength: 20,
      onChanged: _changed,
      decoration: InputDecoration(
        prefixText: '@',
        labelText: 'Tu nick',
        counterText: '',
        helperText: message,
        helperStyle: TextStyle(
          color: good ? Palette.stampGreen : Palette.orangeStrong,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Elección de vehículo y color. Los bloqueados se ven en gris con su pista
/// de desbloqueo y no se pueden elegir.
class VehiclePicker extends StatelessWidget {
  const new({
    required this.vehicle,
    required this.color,
    required this.onVehicle,
    required this.onColor,
    this.isLocked = _lockedAtStart,
    super.key,
  });

  final Vehicle vehicle;
  final VehicleColor color;
  final ValueChanged<Vehicle> onVehicle;
  final ValueChanged<VehicleColor> onColor;

  /// ¿Está bloqueado este vehículo o color? Por defecto, lo no libre desde
  /// el principio (primera vez: nivel 1 y sin logros).
  final bool Function(Object item) isLocked;

  static bool _lockedAtStart(Object item) => switch (item) {
    final Vehicle v => !v.freeAtStart,
    final VehicleColor c => !c.freeAtStart,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final v in Vehicle.values)
              GestureDetector(
                key: Key('vehicle-${v.name}'),
                onTap: isLocked(v) ? null : () => onVehicle(v),
                child: Opacity(
                  opacity: isLocked(v) ? 0.4 : 1,
                  child: Container(
                    width: 74,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: v == vehicle ? Palette.sun : Colors.black12,
                        width: v == vehicle ? 3 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        VehicleArt(
                          vehicle: v,
                          color: isLocked(v) ? VehicleColor.navy : color,
                          size: 44,
                        ),
                        if (isLocked(v))
                          Text(
                            unlockHint(v) ?? '',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Palette.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          children: [
            for (final c in VehicleColor.values)
              Tooltip(
                message: isLocked(c) ? unlockDescription(c) ?? '' : '',
                child: GestureDetector(
                  key: Key('color-${c.name}'),
                  onTap: isLocked(c) ? null : () => onColor(c),
                  child: Opacity(
                    opacity: isLocked(c) ? 0.35 : 1,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c.color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: c == color ? Palette.oceanDark : Colors.white,
                          width: 3,
                        ),
                      ),
                      child: isLocked(c)
                          ? const Icon(
                              Icons.lock,
                              size: 14,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
