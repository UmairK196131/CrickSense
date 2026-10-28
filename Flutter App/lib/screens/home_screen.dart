import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/session_provider.dart';
import '../widgets/stats_card.dart';
import '../widgets/session_card.dart';
import 'camera_screen.dart';
import 'delivery_result_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _showNewSessionDialog(BuildContext context) {
    final titleController = TextEditingController(text: 'Net Practice Spell');
    String selectedPitch = 'turf';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Start New Bowling Session'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                style: const TextStyle(color: CrickSenseColors.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Session Title',
                  labelStyle: const TextStyle(color: CrickSenseColors.textSecondary),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: CrickSenseColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: CrickSenseColors.primaryGreen),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Pitch Surface',
                style: TextStyle(
                  color: CrickSenseColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _pitchChip('turf', 'Turf 22yd', selectedPitch, (val) {
                    setDialogState(() => selectedPitch = val);
                  }),
                  const SizedBox(width: 8),
                  _pitchChip('synthetic', 'Synthetic', selectedPitch, (val) {
                    setDialogState(() => selectedPitch = val);
                  }),
                  const SizedBox(width: 8),
                  _pitchChip('cement', 'Cement', selectedPitch, (val) {
                    setDialogState(() => selectedPitch = val);
                  }),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: CrickSenseColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                final title = titleController.text.trim();
                Provider.of<SessionProvider>(context, listen: false)
                    .createNewSession(title: title, pitchType: selectedPitch);
                Navigator.pop(ctx);
              },
              child: const Text('Start Session'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pitchChip(String val, String label, String selected, ValueChanged<String> onSelected) {
    final isSelected = val == selected;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: CrickSenseColors.primaryGreen,
      backgroundColor: CrickSenseColors.surfaceElevated,
      labelStyle: TextStyle(
        color: isSelected ? Colors.black : CrickSenseColors.textPrimary,
        fontSize: 11,
        fontWeight: FontWeight.bold,
      ),
      onSelected: (_) => onSelected(val),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SessionProvider>(context);
    final user = provider.user;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: CrickSenseColors.primaryGreen.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.sports_cricket,
                color: CrickSenseColors.primaryGreen,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text('CrickSense'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => provider.loadInitialData(),
            tooltip: 'Refresh Sessions',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.loadInitialData(),
        color: CrickSenseColors.primaryGreen,
        backgroundColor: CrickSenseColors.surfaceCard,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // Bowler Profile Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [CrickSenseColors.surfaceElevated, CrickSenseColors.surfaceCard],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: CrickSenseColors.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: CrickSenseColors.primaryGreen.withValues(alpha: 0.2),
                    child: const Icon(Icons.person, color: CrickSenseColors.primaryGreen, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName,
                          style: const TextStyle(
                            color: CrickSenseColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: CrickSenseColors.primaryGreen.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${user.bowlingArm} ${user.bowlingStyle}',
                                style: const TextStyle(
                                  color: CrickSenseColors.primaryGreen,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.tune, color: CrickSenseColors.textSecondary, size: 20),
                    onPressed: () {},
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Performance Metrics Summary Row
            Row(
              children: [
                Expanded(
                  child: StatsCard(
                    title: 'Total Balls',
                    value: '${provider.totalLifetimeBalls}',
                    icon: Icons.sports_baseball,
                    accentColor: CrickSenseColors.primaryGreen,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    title: 'Peak Pace',
                    value: provider.peakSpeedKph.toStringAsFixed(1),
                    unit: 'km/h',
                    icon: Icons.speed,
                    accentColor: CrickSenseColors.speedGold,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    title: 'Avg Pace',
                    value: provider.averageSpeedKph.toStringAsFixed(1),
                    unit: 'km/h',
                    icon: Icons.trending_up,
                    accentColor: CrickSenseColors.zoneFull,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Active Practice Spell Banner
            if (provider.currentSession != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'CURRENT SPELL',
                    style: TextStyle(
                      color: CrickSenseColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showNewSessionDialog(context),
                    icon: const Icon(Icons.add, size: 16, color: CrickSenseColors.primaryGreen),
                    label: const Text(
                      'New Spell',
                      style: TextStyle(color: CrickSenseColors.primaryGreen, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: CrickSenseColors.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: CrickSenseColors.primaryGreen.withValues(alpha: 0.5), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: CrickSenseColors.primaryGreen,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            provider.currentSession!.title,
                            style: const TextStyle(
                              color: CrickSenseColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          '${provider.currentSession!.totalDeliveries} Balls',
                          style: const TextStyle(
                            color: CrickSenseColors.speedGold,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    if (provider.currentSession!.deliveries.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'DELIVERIES IN SPELL (TAP TO VIEW PITCH MAP)',
                        style: TextStyle(
                          color: CrickSenseColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 88,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: provider.currentSession!.deliveries.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final delivery = provider.currentSession!.deliveries[idx];
                            return InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DeliveryResultScreen(
                                      delivery: delivery,
                                      session: provider.currentSession,
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 136,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: CrickSenseColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: CrickSenseColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Ball #${delivery.deliveryNumber}',
                                          style: const TextStyle(
                                            color: CrickSenseColors.textSecondary,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 10,
                                          color: CrickSenseColors.primaryGreen,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '${delivery.releaseSpeedKph.toStringAsFixed(1)} km/h',
                                      style: const TextStyle(
                                        color: CrickSenseColors.speedGold,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      delivery.formattedLength,
                                      style: const TextStyle(
                                        color: CrickSenseColors.primaryGreen,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CameraScreen(
                                    sessionId: provider.currentSession!.id,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.videocam_outlined, size: 18),
                            label: const Text('Record Delivery'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Recent Sessions List
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'RECENT SESSIONS',
                  style: TextStyle(
                    color: CrickSenseColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  '${provider.sessions.length} recorded',
                  style: const TextStyle(color: CrickSenseColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (provider.sessions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'No bowling sessions recorded yet.\nTap below to start your first session!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: CrickSenseColors.textSecondary),
                  ),
                ),
              )
            else
              ...provider.sessions.map((session) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SessionCard(
                      session: session,
                      isSelected: session.id == provider.currentSession?.id,
                      onTap: () {
                        provider.selectSession(session.id);
                      },
                    ),
                  )),

            const SizedBox(height: 70), // Bottom padding for FAB
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: CrickSenseColors.primaryGreen,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text(
          'Record Delivery',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CameraScreen(
                sessionId: provider.currentSession?.id,
              ),
            ),
          );
        },
      ),
    );
  }
}
