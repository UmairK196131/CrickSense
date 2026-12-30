import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/options.dart';
import '../../core/pitch_zones.dart';
import '../../core/validators.dart';
import '../../models/delivery.dart';
import '../../models/video_info.dart';
import '../../services/delivery_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/pitch_picker.dart';
import '../../widgets/upload_dialog.dart';

/// Add a new delivery, or edit an existing one when [existing] is given.
/// Supports manual entry, distance/time calculation, and AI video tracking auto-fill.
class DeliveryFormScreen extends StatefulWidget {
  const DeliveryFormScreen({
    super.key,
    required this.sessionId,
    this.existing,
    this.videos = const [],
    this.initialAnalysis,
  });

  final int sessionId;
  final Delivery? existing;
  final List<VideoInfo> videos;
  final VideoAnalysisResult? initialAnalysis;

  @override
  State<DeliveryFormScreen> createState() => _DeliveryFormScreenState();
}

enum SpeedMode { typed, measured }

class _DeliveryFormScreenState extends State<DeliveryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _number;
  late final TextEditingController _speed;
  late final TextEditingController _distance;
  late final TextEditingController _time;
  late final TextEditingController _swing;
  late final TextEditingController _notes;

  late SpeedMode _mode;
  String? _line;
  String? _length;
  String? _outcome;
  double? _pitchX;
  double? _pitchY;
  bool _accurate = false;
  bool _hitTarget = false;
  bool _beaten = false;
  int? _videoId;
  late List<VideoInfo> _videos;
  bool _saving = false;
  bool _zoneSuggested = false;
  bool _aiTracked = false;
  String? _aiSummary;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final d = widget.existing;
    String fmt(double? v) => v == null ? '' : v.toString();
    _number = TextEditingController(text: d?.deliveryNumber.toString() ?? '');
    _speed = TextEditingController(text: d != null && !d.isSpeedCalculated ? fmt(d.speed) : '');
    _distance = TextEditingController(text: fmt(d?.distance));
    _time = TextEditingController(text: fmt(d?.deliveryTime));
    _swing = TextEditingController(text: fmt(d?.swingAngle));
    _notes = TextEditingController(text: d?.notes ?? '');
    _mode = (d?.isSpeedCalculated ?? false) ? SpeedMode.measured : SpeedMode.typed;
    _aiTracked = d?.isSpeedAiTracked ?? false;
    _line = d?.line;
    _length = d?.length;
    _outcome = d?.outcome;
    _pitchX = d?.pitchX;
    _pitchY = d?.pitchY;
    _accurate = d?.isAccurate ?? false;
    _hitTarget = d?.hitTarget ?? false;
    _beaten = d?.batsmanBeaten ?? false;
    _videoId = d?.videoId;
    _videos = List.of(widget.videos);
    for (final c in [_distance, _time]) {
      c.addListener(() => setState(() {}));
    }
    if (widget.initialAnalysis != null) {
      _applyAnalysis(widget.initialAnalysis!);
    }
  }

  @override
  void dispose() {
    for (final c in [_number, _speed, _distance, _time, _swing, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _parse(TextEditingController c) => double.tryParse(c.text.trim());

  /// Live preview of: speed (km/h) = distance (m) / time (s) x 3.6. The server repeats the calculation.
  double? get _calculatedSpeed {
    final d = _parse(_distance);
    final t = _parse(_time);
    if (d == null || t == null || d <= 0 || t <= 0) return null;
    return d / t * 3.6;
  }

  void _onPitchTap(double x, double y) {
    setState(() {
      _pitchX = x;
      _pitchY = y;
      _line = PitchZones.lineFor(x);
      _length = PitchZones.lengthFor(y);
      _zoneSuggested = true;
    });
  }

  void _applyAnalysis(VideoAnalysisResult analysis) {
    _videoId = analysis.videoId;
    if (!analysis.ballDetected) {
      _aiSummary = analysis.message;
      return;
    }
    _aiTracked = analysis.speed != null;
    if (analysis.speed != null) {
      _mode = SpeedMode.typed;
      _speed.text = analysis.speed!.toStringAsFixed(1);
    }
    if (analysis.distance != null) {
      _distance.text = analysis.distance!.toStringAsFixed(2);
    }
    if (analysis.deliveryTime != null) {
      _time.text = analysis.deliveryTime!.toStringAsFixed(3);
    }
    if (analysis.swingAngle != null) {
      _swing.text = analysis.swingAngle!.toStringAsFixed(1);
    }
    if (analysis.pitchX != null && analysis.pitchY != null) {
      _pitchX = analysis.pitchX;
      _pitchY = analysis.pitchY;
    }
    if (analysis.line != null && CricketOptions.lines.contains(analysis.line)) {
      _line = analysis.line;
    }
    if (analysis.length != null && CricketOptions.lengths.contains(analysis.length)) {
      _length = analysis.length;
    }
    _zoneSuggested = true;
    _aiSummary = '${analysis.message} (Impact: ${analysis.impactVerdict.replaceAll('_', ' ')})';
    if (_notes.text.trim().isEmpty) {
      _notes.text = _aiSummary!;
    }
  }

  Future<void> _analyzeSelectedVideo(int videoId) async {
    final analysis = await analyzeVideoWithProgress(context, videoId: videoId);
    if (analysis == null || !mounted) return;
    setState(() => _applyAnalysis(analysis));
    showMessage(
      context,
      analysis.ballDetected
          ? 'Ball tracked (${analysis.speed?.toStringAsFixed(1) ?? '-'} km/h). Review and tap Save.'
          : analysis.message,
      error: !analysis.ballDetected,
    );
  }

  Future<void> _uploadVideo() async {
    final file = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final video = await uploadVideoWithProgress(context, sessionId: widget.sessionId, path: file.path, fileName: file.name);
    if (video != null && mounted) {
      setState(() {
        _videos.add(video);
        _videoId = video.id;
      });
      await _analyzeSelectedVideo(video.id);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final measured = _mode == SpeedMode.measured;
    final input = DeliveryInput(
      deliveryNumber: int.tryParse(_number.text.trim()),
      speed: measured ? null : _parse(_speed),
      speedSource: (!measured && _aiTracked && _parse(_speed) != null) ? 'ai_tracked' : null,
      distance: _parse(_distance),
      deliveryTime: _parse(_time),
      swingAngle: _parse(_swing),
      line: _line!,
      length: _length!,
      pitchX: _pitchX,
      pitchY: _pitchY,
      pitchLocation: _pitchX == null ? null : PitchZones.label(_pitchX!, _pitchY!),
      isAccurate: _accurate,
      hitTarget: _hitTarget,
      batsmanBeaten: _beaten,
      outcome: _outcome,
      notes: _notes.text,
      videoId: _videoId,
    );
    setState(() => _saving = true);
    try {
      final service = context.read<DeliveryService>();
      final saved = _editing ? await service.update(widget.existing!.id, input) : await service.create(widget.sessionId, input);
      if (!mounted) return;
      showMessage(context, _editing ? 'Delivery updated.' : 'Delivery #${saved.deliveryNumber} saved.');
      Navigator.pop(context, saved);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _calculatedSpeed;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit delivery #${widget.existing!.deliveryNumber}' : 'Add delivery')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _Section('Basic information'),
            TextFormField(
              controller: _number,
              keyboardType: TextInputType.number,
              validator: (v) {
                final text = (v ?? '').trim();
                if (text.isEmpty) return _editing ? 'Delivery number is required' : null;
                final n = int.tryParse(text);
                return (n == null || n < 1 || n > 1000) ? 'Enter a number from 1 to 1000' : null;
              },
              decoration: InputDecoration(
                labelText: 'Delivery number',
                helperText: _editing ? null : 'Leave empty to use the next number automatically',
                prefixIcon: const Icon(Icons.tag),
              ),
            ),
            if (_aiSummary != null) ...[
              const SizedBox(height: 12),
              AppCard(
                highlight: _aiTracked,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(_aiTracked ? Icons.auto_awesome : Icons.info_outline, color: _aiTracked ? AppColors.green : AppColors.amber),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_aiSummary!, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            SegmentedButton<SpeedMode>(
              segments: const [
                ButtonSegment(value: SpeedMode.typed, icon: Icon(Icons.keyboard_outlined), label: Text('Enter / AI speed')),
                ButtonSegment(value: SpeedMode.measured, icon: Icon(Icons.calculate_outlined), label: Text('Distance & time')),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() {
                _mode = s.first;
                if (_mode == SpeedMode.measured) _aiTracked = false;
              }),
            ),
            const SizedBox(height: 12),
            if (_mode == SpeedMode.typed)
              TextFormField(
                controller: _speed,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => _aiTracked = false,
                validator: Validators.optionalNumber(min: 1, max: 200, positive: true, unit: ' km/h'),
                decoration: InputDecoration(
                  labelText: 'Bowling speed (km/h)',
                  helperText: _aiTracked
                      ? 'Auto-extracted from video via AI ball tracking.'
                      : 'From a speed gun, AI video analysis, or typed manually.',
                  prefixIcon: const Icon(Icons.speed),
                ),
              )
            else ...[
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: _distance,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : Validators.optionalNumber(min: 0.1, max: 40, positive: true, unit: ' m')(v),
                    decoration: const InputDecoration(labelText: 'Distance (m)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _time,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : Validators.optionalNumber(min: 0.01, max: 10, positive: true, unit: ' s')(v),
                    decoration: const InputDecoration(labelText: 'Time (s)'),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              AppCard(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  const Icon(Icons.functions, color: AppColors.green),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      preview == null
                          ? 'Speed = distance ÷ time × 3.6 (enter both values)'
                          : 'Calculated speed: ${preview.toStringAsFixed(1)} km/h',
                      style: const TextStyle(color: AppColors.textPrimary),
                    ),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: _swing,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              validator: Validators.optionalNumber(min: -45, max: 45, unit: '°'),
              decoration: const InputDecoration(
                labelText: 'Swing angle (degrees, optional)',
                helperText: 'Only if you measured it manually, e.g. from the video',
                prefixIcon: Icon(Icons.call_split),
              ),
            ),
            const _Section('Pitch location'),
            const Text('Tap where the ball pitched (right-handed batter, viewed from behind the bowler).'),
            const SizedBox(height: 10),
            PitchPicker(x: _pitchX, y: _pitchY, onChanged: _onPitchTap),
            if (_pitchX != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text(PitchZones.label(_pitchX!, _pitchY!), style: const TextStyle(color: AppColors.textPrimary))),
                TextButton(onPressed: () => setState(() => _pitchX = _pitchY = null), child: const Text('Clear')),
              ]),
            ],
            const _Section('Line and length'),
            if (_zoneSuggested)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text('Suggested from the pitch diagram — change them if needed.', style: TextStyle(fontSize: 12, color: AppColors.green)),
              ),
            DropdownButtonFormField<String>(
              key: ValueKey('line_$_line'),
              initialValue: _line,
              decoration: const InputDecoration(labelText: 'Line'),
              items: [for (final l in CricketOptions.lines) DropdownMenuItem(value: l, child: Text(l))],
              onChanged: (v) => setState(() => _line = v),
              validator: (v) => v == null ? 'Choose the line' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('length_$_length'),
              initialValue: _length,
              decoration: const InputDecoration(labelText: 'Length'),
              items: [for (final l in CricketOptions.lengths) DropdownMenuItem(value: l, child: Text(l))],
              onChanged: (v) => setState(() => _length = v),
              validator: (v) => v == null ? 'Choose the length' : null,
            ),
            const _Section('Result'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Delivery was accurate', style: TextStyle(color: AppColors.textPrimary)),
              subtitle: const Text('Used for the accuracy percentage'),
              value: _accurate,
              onChanged: (v) => setState(() => _accurate = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Hit the target', style: TextStyle(color: AppColors.textPrimary)),
              subtitle: const Text('e.g. a marker or cone placed on the pitch'),
              value: _hitTarget,
              onChanged: (v) => setState(() => _hitTarget = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Batter was beaten', style: TextStyle(color: AppColors.textPrimary)),
              value: _beaten,
              onChanged: (v) => setState(() => _beaten = v),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              initialValue: _outcome,
              decoration: const InputDecoration(labelText: 'Outcome (optional)'),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Not recorded')),
                for (final o in CricketOptions.outcomes) DropdownMenuItem<String?>(value: o, child: Text(o)),
              ],
              onChanged: (v) => setState(() => _outcome = v),
            ),
            const _Section('Video and notes'),
            DropdownButtonFormField<int?>(
              key: ValueKey('video_$_videoId'),
              initialValue: _videos.any((v) => v.id == _videoId) ? _videoId : null,
              decoration: const InputDecoration(labelText: 'Delivery video (optional)'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('No video')),
                for (final v in _videos) DropdownMenuItem<int?>(value: v.id, child: Text(v.displayName, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _videoId = v),
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(onPressed: _uploadVideo, icon: const Icon(Icons.upload_outlined), label: const Text('Upload & analyze video')),
                if (_videoId != null)
                  TextButton.icon(
                    onPressed: () => _analyzeSelectedVideo(_videoId!),
                    icon: const Icon(Icons.auto_awesome, color: AppColors.green),
                    label: const Text('Analyze selected video with AI'),
                  ),
              ],
            ),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Delivery notes (optional)', alignLabelWithHint: true),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving ? const ButtonSpinner() : const Icon(Icons.check),
              label: Text(_editing ? 'Save changes' : 'Save delivery'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 10),
        child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: AppColors.green)),
      );
}
