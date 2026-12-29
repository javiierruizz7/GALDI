import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/theme/palette.dart';
import 'package:galdi/features/auth/data/auth_repository.dart';
import 'package:galdi/features/auth/presentation/auth_layout.dart';
import 'package:go_router/go_router.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _State();
}

class _State extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Recuperar contraseña',
      subtitle: 'Te enviaremos un enlace para crear una nueva.',
      children: [
        if (_sent)
          const Text(
            'Te hemos enviado un correo',
            style: TextStyle(
              color: Palette.stampGreen,
              fontWeight: FontWeight.w800,
            ),
          )
        else ...[
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Correo'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Palette.orangeStrong)),
          ],
          const SizedBox(height: 20),
          BusyButton(label: 'Enviar enlace', busy: _busy, onPressed: _submit),
        ],
        TextButton(
          onPressed: () => context.go('/login'),
          child: const Text('Volver a entrar'),
        ),
      ],
    );
  }
}
