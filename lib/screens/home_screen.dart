import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../services/strings.dart';
import 'exercise_select_screen.dart';
import 'walking_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final s = strings;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('home_title')),
        actions: [
          DropdownButton<String>(
            value: langCode,
            underline: const SizedBox(),
            items: AppStrings.languages
                .map((l) => DropdownMenuItem(value: l['code'], child: Text(l['label']!)))
                .toList(),
            onChanged: (v) {
              if (v != null) onLanguageChanged(v);
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: s.t('logout'),
            onPressed: () async {
              await storage.logout();
              onLoggedOut();
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _tile(context, Icons.camera_alt, s.t('start_camera_workout'), () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ExerciseSelectScreen(storage: storage, strings: s)));
            }),
            const SizedBox(height: 16),
            _tile(context, Icons.directions_walk, s.t('start_walk'), () {
              Navigator.push(
                  context, MaterialPageRoute(builder: (_) => WalkingScreen(storage: storage, strings: s)));
            }),
            const SizedBox(height: 16),
            _tile(context, Icons.history, s.t('history'), () {
              Navigator.push(
                  context, MaterialPageRoute(builder: (_) => HistoryScreen(storage: storage, strings: s)));
            }),
            const Spacer(),
            Text(s.t('all_local_notice'),
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        leading: Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
        title: Text(label, style: const TextStyle(fontSize: 18)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
