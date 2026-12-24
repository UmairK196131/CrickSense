import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/options.dart';
import '../../core/validators.dart';
import '../../models/profile.dart';
import '../../providers/auth_provider.dart';
import '../../services/profile_service.dart';
import '../../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.profile});

  final BowlerProfile profile;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _age = TextEditingController(text: widget.profile.age?.toString() ?? '');
  late final _height = TextEditingController(text: widget.profile.height?.toStringAsFixed(0) ?? '');
  late String? _style = widget.profile.bowlingStyle;
  late String? _arm = widget.profile.bowlingArm;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _height.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final updated = await context.read<ProfileService>().updateProfile(
            fullName: _name.text,
            age: int.tryParse(_age.text.trim()),
            bowlingStyle: _style,
            bowlingArm: _arm,
            height: double.tryParse(_height.text.trim()),
          );
      if (!mounted) return;
      context.read<AuthProvider>().updateName(updated.fullName);
      showMessage(context, 'Profile saved.');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            validator: Validators.fullName,
            decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _age,
            keyboardType: TextInputType.number,
            validator: (v) {
              final text = (v ?? '').trim();
              if (text.isEmpty) return null;
              final n = int.tryParse(text);
              return (n == null || n < 8 || n > 80) ? 'Age must be between 8 and 80' : null;
            },
            decoration: const InputDecoration(labelText: 'Age', prefixIcon: Icon(Icons.cake_outlined)),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _style,
            decoration: const InputDecoration(labelText: 'Bowling style', prefixIcon: Icon(Icons.sports_cricket)),
            items: [for (final s in CricketOptions.bowlingStyles) DropdownMenuItem(value: s, child: Text(s))],
            onChanged: (v) => setState(() => _style = v),
          ),
          const SizedBox(height: 16),
          const Text('Bowling arm'),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            emptySelectionAllowed: true,
            segments: [for (final a in CricketOptions.bowlingArms) ButtonSegment(value: a, label: Text(a))],
            selected: _arm == null ? <String>{} : {_arm!},
            onSelectionChanged: (s) => setState(() => _arm = s.isEmpty ? null : s.first),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _height,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: Validators.optionalNumber(min: 100, max: 250, unit: ' cm'),
            decoration: const InputDecoration(labelText: 'Height in cm (optional)', prefixIcon: Icon(Icons.height)),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _saving ? null : _save, child: _saving ? const ButtonSpinner() : const Text('Save profile')),
        ]),
      ),
    );
  }
}
