import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../services/strings.dart';
import 'camera_workout_screen.dart';

/// Shows a short "how to do it" guide for the chosen exercise before the
/// camera opens, so the person knows the correct form (and so the stricter
/// rep-counting in the camera screen makes sense to them).
class ExerciseTutorialScreen extends StatelessWidget {
  final LocalStorageService storage;
  final AppStrings strings;
  final String exerciseType;
  final String label;
  final IconData icon;

  const ExerciseTutorialScreen({
    super.key,
    required this.storage,
    required this.strings,
    required this.exerciseType,
    required this.label,
    required this.icon,
  });

  String _tutorialKey() {
    switch (exerciseType) {
      case 'squat':
        return 'tutorial_squat';
      case 'lunge':
        return 'tutorial_lunge';
      case 'bicep':
        return 'tutorial_bicep';
      case 'situp':
        return 'tutorial_situp';
      case 'jumpingjack':
        return 'tutorial_jumpingjack';
      case 'plank':
        return 'tutorial_plank';
      default:
        return 'tutorial_pushup';
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final theme = Theme.of(context);
    final steps = s.t(_tutorialKey()).split('\n');

    return Scaffold(
      appBar: AppBar(title: Text(label)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 42, color: theme.colorScheme.primary),
                ),
              ),
              const SizedBox(height: 20),
              Text(s.t('how_to_do_it'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 18),
              Expanded(
                child: ListView(
                  children: steps
                      .where((line) => line.trim().isNotEmpty)
                      .map((line) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.check_circle, size: 18, color: theme.colorScheme.primary),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: Text(line.replaceFirst(RegExp(r'^\d+\.\s*'), ''),
                                        style: const TextStyle(fontSize: 15, height: 1.3))),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: Text(s.t('start_workout')),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CameraWorkoutScreen(
                          storage: storage,
                          strings: strings,
                          exerciseType: exerciseType,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
