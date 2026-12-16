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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await widget.storage.getHistory();
    setState(() => _items = items);
  }

  String _label(String type, AppStrings s) {
    switch (type) {
      case 'walk':
        return s.t('exercise_walk');
      case 'squat':
        return s.t('exercise_squat');
      case 'bicep':
        return s.t('exercise_bicep');
      case 'situp':
        return s.t('exercise_situp');
      case 'jumpingjack':
        return s.t('exercise_jumpingjack');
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
      case 'bicep':
        return Icons.sports_gymnastics;
      case 'situp':
        return Icons.accessibility_new;
      case 'jumpingjack':
        return Icons.sports_handball;
      default:
        return Icons.fitness_center;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('history_title'))),
      body: _items.isEmpty
          ? Center(child: Text(s.t('no_history')))
          : ListView.builder(
              itemCount: _items.length,
              itemBuilder: (context, i) {
                final it = _items[i];
                final type = it['type'] as String? ?? '';
                final isWalk = type == 'walk';
                return ListTile(
                  leading: Icon(_icon(type)),
                  title: Text(isWalk
                      ? '${_label(type, s)} — ${it['steps']} ${s.t('steps')}'
                      : '${_label(type, s)} — ${it['reps']} ${s.t('reps')}'),
                  subtitle: Text(it['date'] as String? ?? ''),
                );
              },
            ),
    );
  }
}
