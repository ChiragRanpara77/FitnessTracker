import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../services/strings.dart';
import 'exercise_tutorial_screen.dart';

/// Shows exercises ordered and highlighted according to the goal (body type)
/// the person picked at signup — Six Pack / Just Fit / General Fitness —
/// so the exercises that matter most for that goal show up first.
class ExerciseSelectScreen extends StatefulWidget {
  final LocalStorageService storage;
  final AppStrings strings;

  const ExerciseSelectScreen({super.key, required this.storage, required this.strings});

  @override
  State<ExerciseSelectScreen> createState() => _ExerciseSelectScreenState();
}

class _ExerciseSelectScreenState extends State<ExerciseSelectScreen> {
  String _goal = 'general';
  bool _loading = true;

  // Which exercises are recommended first for each goal, in priority order.
  static const Map<String, List<String>> _goalOrder = {
    'sixpack': ['situp', 'plank', 'pushup', 'bicep', 'squat', 'lunge', 'jumpingjack'],
    'fit': ['jumpingjack', 'squat', 'lunge', 'pushup', 'bicep', 'situp', 'plank'],
    'general': ['squat', 'lunge', 'jumpingjack', 'pushup', 'situp', 'plank', 'bicep'],
  };

  // How many of the top of that order count as "recommended" vs "other".
  static const Map<String, int> _recommendedCount = {
    'sixpack': 3,
    'fit': 3,
    'general': 3,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final goal = await widget.storage.getGoal();
    setState(() {
      _goal = goal;
      _loading = false;
    });
  }

  Map<String, Map<String, dynamic>> _allExercises(AppStrings s) => {
        "pushup": {"label": s.t('exercise_pushup_name'), "icon": Icons.fitness_center},
        "squat": {"label": s.t('exercise_squat_name'), "icon": Icons.airline_seat_legroom_extra},
        "lunge": {"label": s.t('exercise_lunge_name'), "icon": Icons.directions_run},
        "bicep": {"label": s.t('exercise_bicep_name'), "icon": Icons.sports_gymnastics},
        "situp": {"label": s.t('exercise_situp_name'), "icon": Icons.accessibility_new},
        "jumpingjack": {"label": s.t('exercise_jumpingjack_name'), "icon": Icons.sports_handball},
        "plank": {"label": s.t('exercise_plank_name'), "icon": Icons.timer_outlined},
      };

  String _goalLabel(AppStrings s) {
    switch (_goal) {
      case 'sixpack':
        return s.t('goal_sixpack');
      case 'fit':
        return s.t('goal_fit');
      default:
        return s.t('goal_general');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final order = _goalOrder[_goal] ?? _goalOrder['general']!;
    final recCount = _recommendedCount[_goal] ?? 2;
    final all = _allExercises(s);
    final recommended = order.take(recCount).toList();
    final others = order.skip(recCount).toList();

    return Scaffold(
      appBar: AppBar(title: Text(s.t('choose_exercise'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${s.t('recommended_for')} ${_goalLabel(s)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 8),
          ...recommended.map((type) => _exerciseTile(context, type, all[type]!, highlighted: true)),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              s.t('other_exercises'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 8),
            ...others.map((type) => _exerciseTile(context, type, all[type]!, highlighted: false)),
          ],
        ],
      ),
    );
  }

  Widget _exerciseTile(BuildContext context, String type, Map<String, dynamic> info,
      {required bool highlighted}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        color: highlighted ? Theme.of(context).colorScheme.primary.withOpacity(0.12) : null,
        shape: highlighted
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
              )
            : null,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          leading: Icon(info['icon'] as IconData, size: 30),
          title: Text(info['label'] as String, style: const TextStyle(fontSize: 18)),
          trailing: highlighted
              ? Icon(Icons.star, color: Theme.of(context).colorScheme.primary)
              : const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ExerciseTutorialScreen(
                  storage: widget.storage,
                  strings: widget.strings,
                  exerciseType: type,
                  label: info['label'] as String,
                  icon: info['icon'] as IconData,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
