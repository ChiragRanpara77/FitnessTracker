import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../services/strings.dart';

class LoginScreen extends StatefulWidget {
  final LocalStorageService storage;
  final AppStrings strings;
  final String langCode;
  final ValueChanged<String> onLanguageChanged;
  final VoidCallback onLoggedIn;

  const LoginScreen({
    super.key,
    required this.storage,
    required this.strings,
    required this.langCode,
    required this.onLanguageChanged,
    required this.onLoggedIn,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  bool _existingProfile = false;
  String? _savedName;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final has = await widget.storage.hasProfile();
    final name = await widget.storage.getUsername();
    setState(() {
      _existingProfile = has;
      _savedName = name;
    });
  }

  Future<void> _submit() async {
    if (_existingProfile) {
      final ok = await widget.storage.checkPin(_pinCtrl.text.trim());
      if (ok) {
        widget.onLoggedIn();
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Wrong PIN')));
      }
    } else {
      if (_nameCtrl.text.trim().isEmpty || _pinCtrl.text.trim().length != 4) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Enter name and a 4-digit PIN')));
        return;
      }
      await widget.storage.createProfile(_nameCtrl.text.trim(), _pinCtrl.text.trim());
      widget.onLoggedIn();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  DropdownButton<String>(
                    value: widget.langCode,
                    dropdownColor: const Color(0xFF1B1D22),
                    items: AppStrings.languages
                        .map((l) => DropdownMenuItem(value: l['code'], child: Text(l['label']!)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) widget.onLanguageChanged(v);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Icon(Icons.fitness_center, size: 72, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(s.t('app_name'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(s.t('login_title'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 32),
              if (_existingProfile) ...[
                Text('${_savedName ?? ''}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 12),
                TextField(
                  controller: _pinCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: InputDecoration(labelText: s.t('pin'), border: const OutlineInputBorder()),
                ),
              ] else ...[
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(labelText: s.t('username'), border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pinCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: InputDecoration(labelText: s.t('pin'), border: const OutlineInputBorder()),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _submit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(_existingProfile ? s.t('continue') : s.t('create_profile')),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                s.t('all_local_notice'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
