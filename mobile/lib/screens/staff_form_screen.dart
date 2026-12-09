import 'package:flutter/material.dart';

import '../widgets/workspace_intro.dart';

import '../services/api_exception.dart';
import '../services/user_service.dart';
import '../widgets/error_banner.dart';

class StaffFormScreen extends StatefulWidget {
  const StaffFormScreen({super.key});

  @override
  State<StaffFormScreen> createState() => _StaffFormScreenState();
}

class _StaffFormScreenState extends State<StaffFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = UserService();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.create(
        username: _username.text,
        fullName: _name.text,
        password: _password.text,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add staff')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const WorkspaceIntro(
                icon: Icons.person_add_alt_1,
                title: 'Invite your team',
                subtitle: 'Create an account for a staff member. They can sell and view stock without owner financial details.',
              ),
              const SizedBox(height: 20),
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _name,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return 'Enter the full name';
                  if (t.length > 100) return 'Name is too long';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _username,
                enabled: !_saving,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixIcon: Icon(Icons.alternate_email),
                  helperText: 'Letters, numbers, dots, dashes or underscores',
                ),
                validator: (v) =>
                    RegExp(r'^[a-z0-9._-]{3,30}$')
                        .hasMatch((v ?? '').trim().toLowerCase())
                    ? null
                    : 'Use 3-30 letters, numbers, dots, dashes or underscores',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                enabled: !_saving,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  helperText: 'At least 8 characters',
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) {
                  final t = v ?? '';
                  if (t.length < 8) return 'At least 8 characters';
                  if (t.length > 72) return 'At most 72 characters';
                  return null;
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'Give this username and password to your assistant. They sign in on their own phone.',
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Create account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
