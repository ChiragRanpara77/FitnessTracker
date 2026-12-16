import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../services/strings.dart';

class GoalScreen extends StatelessWidget {
  final LocalStorageService storage;
  final AppStrings strings;
  final VoidCallback onGoalChosen;

  const GoalScreen({super.key, required this.storage, required this.strings, required this.onGoalChosen});

  Future<void> _pick(String goal) async {
    await storage.setGoal(goal);
    onGoalChosen();
  }

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final options = [
      {"key": "sixpack", "label": s.t('goal_sixpack'), "icon": Icons.whatshot},
      {"key": "fit", "label": s.t('goal_fit'), "icon": Icons.directions_run},
      {"key": "general", "label": s.t('goal_general'), "icon": Icons.favorite},
    ];
    return Scaffold(
      appBar: AppBar(title: Text(s.t('choose_goal'))),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: options.map((o) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Card(
                child: ListTile(
                  leading: Icon(o['icon'] as IconData, size: 32),
                  title: Text(o['label'] as String, style: const TextStyle(fontSize: 18)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _pick(o['key'] as String),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
