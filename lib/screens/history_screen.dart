import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../services/strings.dart';

class HistoryScreen extends StatefulWidget {
  final LocalStorageService storage;
  final AppStrings strings;

  const HistoryScreen({super.key, required this.storage, required this.strings});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, dynamic>> _items = [];
  Map<String, int> _stats = const {'totalSessions': 0, 'thisWeek': 0, 'streak': 0};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await widget.storage.getHistory();
    final stats = await widget.storage.getStats();
    if (!mounted) return;
    setState(() {
      _items = items;
      _stats = stats;
    });
  }

  String _label(String type, AppStrings s) {
    switch (type) {
      case 'walk':
        return s.t('exercise_walk');
      case 'squat':
        return s.t('exercise_squat');
      case 'lunge':
        return s.t('exercise_lunge');
      case 'bicep':
        return s.t('exercise_bicep');
      case 'situp':
        return s.t('exercise_situp');
      case 'jumpingjack':
        return s.t('exercise_jumpingjack');
      case 'plank':
        return s.t('exercise_plank');
      default:
        return s.t('exercise_pushup');
    }
  }

  IconData _icon(String type) {
    switch (type) {
      case 'walk':
        return Icons.directions_walk;
      case 'squat':
        return Icons.airline_seat_legroom_extra;
      case 'lunge':
        return Icons.directions_run;
      case 'bicep':
        return Icons.sports_gymnastics;
      case 'situp':
        return Icons.accessibility_new;
      case 'jumpingjack':
        return Icons.sports_handball;
      case 'plank':
        return Icons.timer_outlined;
      default:
        return Icons.fitness_center;
    }
  }

  String _metric(Map<String, dynamic> it, String type, AppStrings s) {
    if (type == 'walk') {
      return '${it['steps']} ${s.t('steps')}';
    }
    if (type == 'plank') {
      return '${it['duration']} ${s.t('sec_held')}';
    }
    return '${it['reps']} ${s.t('reps')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('history_title'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                    child: _statChip(context, Icons.local_fire_department, '${_stats['streak']}',
                        s.t('current_streak'), Colors.deepOrange)),
                const SizedBox(width: 10),
                Expanded(
                    child: _statChip(context, Icons.emoji_events, '${_stats['totalSessions']}',
                        s.t('total_sessions'), Colors.indigo)),
                const SizedBox(width: 10),
                Expanded(
                    child: _statChip(context, Icons.calendar_today, '${_stats['thisWeek']}',
                        s.t('this_week'), Colors.teal)),
              ],
            ),
          ),
          Expanded(
            child: _items.isEmpty
                ? Center(child: Text(s.t('no_history')))
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 8),
                    itemCount: _items.length,
                    itemBuilder: (context, i) {
                      final it = _items[i];
                      final type = it['type'] as String? ?? '';
                      return ListTile(
                        leading: Icon(_icon(type)),
                        title: Text('${_label(type, s)} — ${_metric(it, type, s)}'),
                        subtitle: Text(it['date'] as String? ?? ''),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statChip(BuildContext context, IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.13),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }
}
