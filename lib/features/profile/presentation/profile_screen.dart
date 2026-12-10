import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/art/vehicle_art.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/auth/data/auth_repository.dart';
import 'package:galdi/features/map/data/map_repository.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';
import 'package:galdi/features/profile/presentation/identity_widgets.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).value;
    final map = ref.watch(worldMapProvider).value;
    final streak = ref.watch(streakProvider).value;
    final theme = ref.watch(themeModeProvider);
    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final sea = map?.next?.cefr ?? profile.startLevel ?? 'A1';
    final learned = map?.islands.fold<int>(0, (s, i) => s + i.learned) ?? 0;
    final mastered = map?.islands.fold<int>(0, (s, i) => s + i.mastered) ?? 0;
    final nick = profile.nickname ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: VehicleArt(
              vehicle: profile.vehicle,
              color: profile.color,
              size: 110,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '@$nick',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              IconButton(
                tooltip: 'Cambiar nick',
                onPressed: () => _editNick(context, ref),
                icon: const Icon(Icons.edit, size: 20),
              ),
            ],
          ),
          Text(
            'navegando en $sea',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Palette.muted),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _Stat(value: '${streak?.current ?? 0}', label: 'racha'),
              _Stat(value: '$learned', label: 'aprendidas'),
              _Stat(value: '$mastered', label: 'dominadas'),
            ],
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.directions_boat),
            title: const Text('Cambiar vehículo'),
            onTap: () => _editVehicle(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.brightness_6),
            title: const Text('Tema'),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('Sistema'),
                  ),
                  ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
                ],
                selected: {theme},
                onSelectionChanged: (s) =>
                    ref.read(themeModeProvider.notifier).set(s.first),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Cerrar sesión'),
            onTap: () => ref.read(authRepositoryProvider).signOut(),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text(
              'Borrar cuenta',
              style: TextStyle(color: Colors.red),
            ),
            onTap: () => _deleteAccount(context, ref, nick),
          ),
        ],
      ),
    );
  }

  Future<void> _editNick(BuildContext context, WidgetRef ref) async {
    final profile = ref.read(currentProfileProvider).value!;
    await showDialog<void>(
      context: context,
      builder: (_) => _NickDialog(initial: profile.nickname ?? ''),
    );
  }

  Future<void> _editVehicle(BuildContext context, WidgetRef ref) async {
    final profile = ref.read(currentProfileProvider).value!;
    var vehicle = profile.vehicle;
    var color = profile.color;
    await showModalBottomSheet<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VehiclePicker(
                vehicle: vehicle,
                color: color,
                onVehicle: (v) => set(() => vehicle = v),
                onColor: (v) => set(() => color = v),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  await _save(ref, profile.nickname!, vehicle, color);
                  if (c.mounted) Navigator.of(c).pop();
                },
                child: const Text('Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteAccount(
    BuildContext context,
    WidgetRef ref,
    String nick,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteDialog(nick: nick),
    );
    if (!(confirmed ?? false)) return;
    await ref.read(profileRepositoryProvider).deleteAccount();
    if (context.mounted) context.go('/login');
  }
}

Future<NicknameStatus> _save(
  WidgetRef ref,
  String nickname,
  Vehicle vehicle,
  VehicleColor color,
) async {
  final status = await ref
      .read(profileRepositoryProvider)
      .saveIdentity(nickname: nickname, vehicle: vehicle, color: color);
  if (status == NicknameStatus.ok) ref.invalidate(currentProfileProvider);
  return status;
}

class _NickDialog extends ConsumerStatefulWidget {
  const new({required this.initial});

  final String initial;

  @override
  ConsumerState<_NickDialog> createState() => _NickDialogState();
}

class _NickDialogState extends ConsumerState<_NickDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  bool _valid = false;
  NicknameStatus? _server;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Cambiar nick'),
    content: NicknameField(
      controller: _controller,
      serverStatus: _server,
      onValidity: (ok) => setState(() {
        _valid = ok;
        _server = null;
      }),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _valid
            ? () async {
                final p = ref.read(currentProfileProvider).value!;
                final status = await _save(
                  ref,
                  _controller.text.trim(),
                  p.vehicle,
                  p.color,
                );
                if (!context.mounted) return;
                if (status == NicknameStatus.ok) {
                  Navigator.of(context).pop();
                } else {
                  setState(() => _server = status);
                }
              }
            : null,
        child: const Text('Guardar'),
      ),
    ],
  );
}

class _DeleteDialog extends StatefulWidget {
  const new({required this.nick});

  final String nick;

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Borrar cuenta'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Se borrarán tu progreso y tu cuenta para siempre. '
          'Escribe «${widget.nick}» para confirmar.',
        ),
        TextField(
          key: const Key('delete-confirm'),
          controller: _controller,
          autocorrect: false,
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: Colors.red),
        onPressed: _controller.text == widget.nick
            ? () => Navigator.of(context).pop(true)
            : null,
        child: const Text('Borrar'),
      ),
    ],
  );
}

class _Stat extends StatelessWidget {
  const new({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Palette.oceanDark,
          ),
        ),
        Text(label, style: const TextStyle(color: Palette.muted)),
      ],
    ),
  );
}
