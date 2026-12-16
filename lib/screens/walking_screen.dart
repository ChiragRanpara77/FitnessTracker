import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/local_storage_service.dart';
import '../services/strings.dart';

class WalkingScreen extends StatefulWidget {
  final LocalStorageService storage;
  final AppStrings strings;

  const WalkingScreen({super.key, required this.storage, required this.strings});

  @override
  State<WalkingScreen> createState() => _WalkingScreenState();
}

class _WalkingScreenState extends State<WalkingScreen> {
  StreamSubscription<StepCount>? _sub;
  int _startSteps = -1;
  int _currentSteps = 0;
  bool _running = false;
  bool _permissionDenied = false;

  Future<void> _start() async {
    final status = await Permission.activityRecognition.request();
    if (!status.isGranted) {
      setState(() => _permissionDenied = true);
      return;
    }
    setState(() {
      _running = true;
      _startSteps = -1;
      _currentSteps = 0;
      _permissionDenied = false;
    });
    _sub = Pedometer.stepCountStream().listen((event) {
      if (_startSteps < 0) {
        _startSteps = event.steps;
      }
      setState(() => _currentSteps = event.steps - _startSteps);
    }, onError: (_) {});
  }

  Future<void> _stop() async {
    await _sub?.cancel();
    setState(() => _running = false);
    if (_currentSteps > 0) {
      await widget.storage.addSession({
        'type': 'walk',
        'steps': _currentSteps,
        'date': DateTime.now().toString().substring(0, 16),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.strings.t('saved_session'))));
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('walk_title'))),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(s.t('steps'), style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 8),
            Text('$_currentSteps',
                style: const TextStyle(fontSize: 72, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            if (_permissionDenied)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(s.t('activity_permission_needed'),
                    textAlign: TextAlign.center, style: const TextStyle(color: Colors.orange)),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _running ? _stop : _start,
              style: FilledButton.styleFrom(
                backgroundColor: _running ? Colors.redAccent : null,
                minimumSize: const Size(180, 50),
              ),
              child: Text(_running ? s.t('stop') : s.t('start')),
            ),
          ],
        ),
      ),
    );
  }
}
