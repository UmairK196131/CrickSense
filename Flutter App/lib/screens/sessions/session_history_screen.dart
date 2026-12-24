import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/bowling_session.dart';
import '../../services/session_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/session_tile.dart';
import 'active_session_screen.dart';
import 'new_session_screen.dart';
import 'session_detail_screen.dart';

/// All sessions from the database, with search, date range and status filters.
class SessionHistoryScreen extends StatefulWidget {
  const SessionHistoryScreen({super.key});

  @override
  State<SessionHistoryScreen> createState() => _SessionHistoryScreenState();
}

class _SessionHistoryScreenState extends State<SessionHistoryScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  DateTimeRange? _range;
  String? _status; // null = all
  List<BowlingSession>? _sessions;
  Object? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final result = await context.read<SessionService>().list(search: _search.text, from: _range?.start, to: _range?.end, status: _status);
      if (mounted) {
        setState(() {
          _sessions = result;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: _range,
      helpText: 'Filter sessions by date',
    );
    if (picked != null) {
      setState(() => _range = picked);
      _load();
    }
  }

  Future<void> _delete(BowlingSession s) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete session?',
      message: '"${s.sessionName}" and its ${s.totalDeliveries} deliveries and ${s.videoCount} video(s) will be permanently deleted.',
      confirm: 'Delete',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.read<SessionService>().delete(s.id);
      if (!mounted) return;
      showMessage(context, 'Session deleted.');
      _load();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _open(BowlingSession s) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => s.isActive ? ActiveSessionScreen(sessionId: s.id) : SessionDetailScreen(sessionId: s.id)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final filtersActive = _range != null || _status != null || _search.text.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session history'),
        actions: [
          IconButton(
            tooltip: 'New session',
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const NewSessionScreen()));
              _load();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search by name, location or notes',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(icon: const Icon(Icons.clear), onPressed: () {
                        _search.clear();
                        _load();
                      }),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ActionChip(
                  avatar: const Icon(Icons.date_range, size: 18),
                  label: Text(_range == null ? 'Any date' : '${Fmt.date(_range!.start)} – ${Fmt.date(_range!.end)}'),
                  onPressed: _pickRange,
                ),
                if (_range != null) ...[
                  const SizedBox(width: 6),
                  ActionChip(label: const Text('Clear dates'), onPressed: () {
                    setState(() => _range = null);
                    _load();
                  }),
                ],
                const SizedBox(width: 8),
                for (final option in const [(null, 'All'), ('active', 'Active'), ('completed', 'Completed')]) ...[
                  ChoiceChip(
                    label: Text(option.$2),
                    selected: _status == option.$1,
                    onSelected: (_) {
                      setState(() => _status = option.$1);
                      _load();
                    },
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2, color: AppColors.green, backgroundColor: Colors.transparent),
          Expanded(child: _list(filtersActive)),
        ],
      ),
    );
  }

  Widget _list(bool filtersActive) {
    if (_error != null && _sessions == null) return ErrorView(error: _error!, onRetry: _load);
    final sessions = _sessions;
    if (sessions == null) return const Center(child: CircularProgressIndicator());
    if (sessions.isEmpty) {
      return EmptyState(
        icon: filtersActive ? Icons.search_off : Icons.history,
        title: filtersActive ? 'No matching sessions' : 'No sessions yet',
        message: filtersActive ? 'Try a different search or date range.' : 'Your completed and active sessions will appear here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: sessions.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('${sessions.length} session(s) · long-press to delete', style: const TextStyle(fontSize: 12)),
            );
          }
          final s = sessions[i - 1];
          return SessionTile(session: s, onTap: () => _open(s), onLongPress: () => _delete(s));
        },
      ),
    );
  }
}
