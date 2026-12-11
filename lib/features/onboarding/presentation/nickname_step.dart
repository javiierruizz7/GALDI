import 'package:flutter/material.dart';
import 'package:galdi/features/profile/domain/profile.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';
import 'package:galdi/features/profile/presentation/identity_widgets.dart';

/// Paso 1: @nick, vehículo y color.
class NicknameStep extends StatelessWidget {
  const new({
    required this.controller,
    required this.vehicle,
    required this.color,
    required this.serverStatus,
    required this.onValidity,
    required this.onVehicle,
    required this.onColor,
    super.key,
  });

  final TextEditingController controller;
  final Vehicle vehicle;
  final VehicleColor color;
  final NicknameStatus? serverStatus;
  final ValueChanged<bool> onValidity;
  final ValueChanged<Vehicle> onVehicle;
  final ValueChanged<VehicleColor> onColor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Title('¿Cómo te llamarán en el viaje?'),
      NicknameField(
        controller: controller,
        serverStatus: serverStatus,
        onValidity: onValidity,
      ),
      const SizedBox(height: 18),
      const Text(
        'Elige tu vehículo',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      VehiclePicker(
        vehicle: vehicle,
        color: color,
        onVehicle: onVehicle,
        onColor: onColor,
      ),
    ],
  );
}

class _Title extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Text(
      text,
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
    ),
  );
}
