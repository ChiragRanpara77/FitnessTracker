import 'package:flutter/material.dart';
import 'services/local_storage_service.dart';
import 'services/strings.dart';
import 'screens/login_screen.dart';
import 'screens/goal_screen.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const FitnessMateApp());
}

class FitnessMateApp extends StatefulWidget {
  const FitnessMateApp({super.key});

  @override
  State<FitnessMateApp> createState() => _FitnessMateAppState();
}

class _FitnessMateAppState extends State<FitnessMateApp> {
  final _storage = LocalStorageService();
  String _langCode = 'gu';
  bool _loading = true;
  bool _hasProfile = false;
  bool _hasGoal = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final lang = await _storage.getLanguage();
    final hasProfile = await _storage.hasProfile();
    final hasGoal = await _storage.hasChosenGoal();
    setState(() {
      _langCode = lang;
      _hasProfile = hasProfile;
      _hasGoal = hasGoal;
      _loading = false;
    });
  }

  void onLanguageChanged(String code) {
    setState(() => _langCode = code);
    _storage.setLanguage(code);
  }

  void onLoggedIn() {
    setState(() => _hasProfile = true);
  }

  void onGoalChosen() {
    setState(() => _hasGoal = true);
  }

  void onLoggedOut() {
    setState(() {
      _hasProfile = false;
      _hasGoal = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_langCode);
    Widget home;
    if (_loading) {
      home = const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else if (!_hasProfile) {
      home = LoginScreen(
        storage: _storage,
        strings: strings,
        langCode: _langCode,
        onLanguageChanged: onLanguageChanged,
        onLoggedIn: onLoggedIn,
      );
    } else if (!_hasGoal) {
      home = GoalScreen(storage: _storage, strings: strings, onGoalChosen: onGoalChosen);
    } else {
      home = HomeScreen(
        storage: _storage,
        strings: strings,
        langCode: _langCode,
        onLanguageChanged: onLanguageChanged,
        onLoggedOut: onLoggedOut,
      );
    }

    return MaterialApp(
      title: 'FitnessMate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00E5A8),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0E0F12),
      ),
      home: home,
    );
  }
}
