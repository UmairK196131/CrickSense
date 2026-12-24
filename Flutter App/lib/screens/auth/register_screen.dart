import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../home/home_shell.dart';
import 'auth_scaffold.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  static const route = '/register';

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    try {
      await context.read<AuthProvider>().register(
            fullName: _name.text,
            email: _email.text,
            password: _password.text,
            confirmPassword: _confirm.text,
          );
      if (!mounted) return;
      showMessage(context, 'Account created. Complete your bowler profile from the Profile tab.');
      Navigator.pushNamedAndRemoveUntil(context, HomeShell.route, (_) => false);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    return AuthScaffold(
      title: 'Create account',
      subtitle: 'Start tracking every spell you bowl.',
      footer: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Already registered? '),
          TextButton(onPressed: () => Navigator.pushReplacementNamed(context, LoginScreen.route), child: const Text('Log in')),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) AuthErrorBanner(_error!),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: Validators.fullName,
              decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.email,
              decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
            ),
            const SizedBox(height: 14),
            PasswordField(controller: _password, label: 'Password', validator: Validators.password, textInputAction: TextInputAction.next),
            const Padding(
              padding: EdgeInsets.only(top: 6, left: 4),
              child: Text('At least 8 characters with a letter and a number.', style: TextStyle(fontSize: 12)),
            ),
            const SizedBox(height: 14),
            PasswordField(
              controller: _confirm,
              label: 'Confirm password',
              validator: Validators.confirm(() => _password.text),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: busy ? null : _submit, child: busy ? const ButtonSpinner() : const Text('Create account')),
          ],
        ),
      ),
    );
  }
}
