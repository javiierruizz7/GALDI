import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/auth/data/auth_repository.dart';
import 'package:galdi/features/auth/presentation/auth_layout.dart';

/// Tras abrir el enlace de invitación o de recuperación.
class SetPasswordScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SetPasswordScreen> createState() => _State();
}

class _State extends ConsumerState<SetPasswordScreen> {
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_password.text.length < 8) {
      setState(() => _error = 'Mínimo 8 caracteres');
      return;
    }
    if (_password.text != _repeat.text) {
      setState(() => _error = 'No coinciden');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).setPassword(_password.text);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Crea tu contraseña',
      subtitle: 'La usarás para entrar desde cualquier móvil.',
      children: [
        TextField(
          controller: _password,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          decoration: const InputDecoration(labelText: 'Contraseña nueva'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _repeat,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Repítela'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Palette.orangeStrong)),
        ],
        const SizedBox(height: 20),
        BusyButton(
          label: 'Guardar contraseña',
          busy: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
