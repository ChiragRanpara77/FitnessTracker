import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../services/strings.dart';
import 'exercise_select_screen.dart';
import 'walking_screen.dart';
import 'history_screen.dart';

/// Modern dashboard-style home screen: a greeting, three quick stat cards
/// (streak / total sessions / sessions this week, all computed from the
/// local history — nothing from a server), then a grid of quick-start
/// actions.
class HomeScreen extends StatefulWidget {
  final LocalStorageService storage;
  final AppStrings strings;
  final String langCode;
  final ValueChanged<String> onLanguageChanged;
  final VoidCallback onLoggedOut;

  const HomeScreen({
    super.key,
    required this.storage,
    required this.strings,
    required this.langCode,
    required this.onLanguageChanged,
    required this.onLoggedOut,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _username;
  Map<String, int> _stats = const {'totalSessions': 0, 'thisWeek': 0, 'streak': 0};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final name = await widget.storage.getUsername();
    final stats = await widget.storage.getStats();
    if (!mounted) return;
    setState(() {
      _username = name;
      _stats = stats;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
                    child: Icon(Icons.person, color: theme.colorScheme.primary, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('welcome_back'),
                            style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
                        Text(_username ?? '',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  DropdownButton<String>(
                    value: widget.langCode,
                    underline: const SizedBox(),
                    items: AppStrings.languages
                        .map((l) => DropdownMenuItem(value: l['code'], child: Text(l['label']!)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) widget.onLanguageChanged(v);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout),
                    tooltip: s.t('logout'),
                    onPressed: () async {
                      await widget.storage.logout();
                      widget.onLoggedOut();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: _statCard(context, Icons.local_fire_department, '${_stats['streak']}',
                        s.t('current_streak'), Colors.deepOrange),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(context, Icons.emoji_events, '${_stats['totalSessions']}',
                        s.t('total_sessions'), Colors.indigo),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(context, Icons.calendar_today, '${_stats['thisWeek']}',
                        s.t('this_week'), Colors.teal),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(s.t('quick_start'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.05,
                children: [
                  _actionCard(context, Icons.camera_alt, s.t('start_camera_workout'),
                      theme.colorScheme.primary, () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                ExerciseSelectScreen(storage: widget.storage, strings: s)));
                  }),
                  _actionCard(context, Icons.directions_walk, s.t('start_walk'), Colors.teal, () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => WalkingScreen(storage: widget.storage, strings: s)));
                  }),
                  _actionCard(context, Icons.history, s.t('history'), Colors.deepPurple, () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => HistoryScreen(storage: widget.storage, strings: s)));
                  }),
                  _noticeCard(context, s.t('all_local_notice')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard(BuildContext context, IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.13),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  Widget _actionCard(
      BuildContext context, IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 30, color: color),
            const SizedBox(height: 10),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noticeCard(BuildContext context, String text) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade700.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline, size: 22, color: Colors.grey.shade500),
          const SizedBox(height: 10),
          Text(
            text,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
