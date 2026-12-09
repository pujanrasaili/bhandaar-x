import 'package:flutter/material.dart';

import '../widgets/workspace_intro.dart';

import '../models/staff_user.dart';
import '../services/api_exception.dart';
import '../services/user_service.dart';
import '../widgets/message_view.dart';
import 'staff_form_screen.dart';

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  final _service = UserService();
  List<StaffUser> _users = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final users = await _service.list();
      if (!mounted) return;
      setState(() {
        _users = users;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _toast(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _add() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const StaffFormScreen()),
    );
    if (mounted && added == true) _load();
  }

  Future<void> _toggleActive(StaffUser user) async {
    final activate = !user.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          activate
              ? 'Activate ${user.fullName}?'
              : 'Deactivate ${user.fullName}?',
        ),
        content: Text(
          activate ? 'They will be able to sign in again.' : 'They will not be able to sign in. A session that is already open ends on its next request.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(activate ? 'Activate' : 'Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _service.setActive(user.id, activate);
      if (!mounted) return;
      _toast(
        activate
            ? '${user.fullName} activated'
            : '${user.fullName} deactivated',
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      _toast(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Staff accounts')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: _add,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add staff'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading && _users.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return MessageView(
        icon: Icons.cloud_off,
        message: _error!,
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: _users.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          if (i == 0) {
            final staffCount = _users.where((u) => !u.isOwner).length;
            final active = _users.where((u) => !u.isOwner && u.isActive).length;
            return WorkspaceIntro(
              icon: Icons.groups_outlined,
              title: 'Your team',
              subtitle:
                  '$active active staff of $staffCount. Owners manage access; staff sign in with their own accounts.',
            );
          }
          final u = _users[i - 1];
          return Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .secondaryContainer,
                foregroundColor: Theme.of(context)
                    .colorScheme
                    .onSecondaryContainer,
                child: Icon(
                  u.isOwner
                      ? Icons.verified_user_outlined
                      : Icons.person_outline,
                ),
              ),
              title: Text(
                u.fullName,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '@${u.username} · ${u.isOwner
                    ? 'Owner'
                    : u.isActive
                    ? 'Active'
                    : 'Inactive'}',
              ),
              trailing: u.isOwner
                  ? const Icon(Icons.verified_user_outlined)
                  : Semantics(
                      label: 'Access for ${u.fullName}',
                      child: Switch(
                        value: u.isActive,
                        onChanged: (_) => _toggleActive(u),
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}
