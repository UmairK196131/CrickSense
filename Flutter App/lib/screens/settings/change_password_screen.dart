import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../auth/auth_scaffold.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await context.read<AuthProvider>().changePassword(current: _current.text, newPassword: _new.text, confirm: _confirm.text);
      if (!mounted) return;
      showMessage(context, 'Password changed.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          PasswordField(controller: _current, label: 'Current password', validator: (v) => (v ?? '').isEmpty ? 'Enter your current password' : null),
          const SizedBox(height: 14),
          PasswordField(controller: _new, label: 'New password', validator: Validators.password),
          const SizedBox(height: 14),
          PasswordField(controller: _confirm, label: 'Confirm new password', validator: Validators.confirm(() => _new.text, 'New passwords do not match')),
          const SizedBox(height: 24),
          FilledButton(onPressed: busy ? null : _submit, child: busy ? const ButtonSpinner() : const Text('Update password')),
        ]),
      ),
    );
  }
}
