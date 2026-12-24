import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/options.dart';
import '../../core/validators.dart';
import '../../services/profile_service.dart';
import '../../services/session_service.dart';
import '../../widgets/common.dart';
import 'active_session_screen.dart';

class NewSessionScreen extends StatefulWidget {
  const NewSessionScreen({super.key});

  @override
  State<NewSessionScreen> createState() => _NewSessionScreenState();
}

class _NewSessionScreenState extends State<NewSessionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(text: 'Practice · ${DateFormat('d MMM').format(DateTime.now())}');
  final _location = TextEditingController();
  final _notes = TextEditingController();
  String? _style;
  String _arm = CricketOptions.bowlingArms.first;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _prefillFromProfile();
  }

  /// Use the bowler profile's style and arm as defaults.
  Future<void> _prefillFromProfile() async {
    try {
      final profile = await context.read<ProfileService>().getProfile();
      if (!mounted) return;
      setState(() {
        _style ??= profile.bowlingStyle;
        if (profile.bowlingArm != null) _arm = profile.bowlingArm!;
      });
    } catch (_) {
      // Not critical: the user can still choose manually.
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final session = await context.read<SessionService>().create(
            name: _name.text,
            bowlingStyle: _style,
            bowlingArm: _arm,
            location: _location.text,
            notes: _notes.text,
          );
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ActiveSessionScreen(sessionId: session.id)));
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New bowling session')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              maxLength: 100,
              validator: (v) => Validators.required(v, 'Session name'),
              decoration: const InputDecoration(labelText: 'Session name', prefixIcon: Icon(Icons.edit_note)),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _style,
              decoration: const InputDecoration(labelText: 'Bowling style', prefixIcon: Icon(Icons.sports_cricket)),
              items: [for (final s in CricketOptions.bowlingStyles) DropdownMenuItem(value: s, child: Text(s))],
              onChanged: (v) => setState(() => _style = v),
              validator: (v) => v == null ? 'Choose a bowling style' : null,
            ),
            const SizedBox(height: 16),
            const Text('Bowling arm'),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [for (final a in CricketOptions.bowlingArms) ButtonSegment(value: a, label: Text(a))],
              selected: {_arm},
              onSelectionChanged: (s) => setState(() => _arm = s.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _location,
              maxLength: 150,
              decoration: const InputDecoration(labelText: 'Practice location (optional)', prefixIcon: Icon(Icons.place_outlined)),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              maxLength: 2000,
              decoration: const InputDecoration(labelText: 'Notes (optional)', alignLabelWithHint: true),
            ),
            const SizedBox(height: 4),
            const Text('Session ID, date, start time and status are recorded automatically.', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _start,
              icon: _saving ? const ButtonSpinner() : const Icon(Icons.play_arrow_rounded),
              label: const Text('Start session'),
            ),
          ],
        ),
      ),
    );
  }
}
