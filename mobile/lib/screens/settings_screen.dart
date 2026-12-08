import '../services/theme_service.dart';

import 'package:flutter/material.dart';

import '../services/session.dart';
import 'change_password_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Session.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(user?.fullName ?? 'Account'),
              subtitle: Text(user?.username ?? ''),
              trailing: Text(user?.isAdmin == true ? 'Owner' : 'Staff'),
            ),
          ),
          const SizedBox(height: 24),
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          Card(
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: ThemeService.mode,
              builder: (context, mode, child) {
                return SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Dark Mode'),
                  subtitle: const Text('Change application appearance'),
                  value: mode == ThemeMode.dark,
                  onChanged: (enabled) async {
                    try {
                      await ThemeService.setDarkMode(enabled);
                    } catch (_) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Unable to save theme preference'),
                        ),
                      );
                    }
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          Text('Security', style: Theme.of(context).textTheme.titleMedium),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Change Password'),
              subtitle: const Text('Update your account password'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Application', style: Theme.of(context).textTheme.titleMedium),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About BhandaarX'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'BhandaarX',
                applicationIcon: const Icon(
                  Icons.inventory_2_outlined,
                  size: 40,
                ),
                children: const [
                  Text(
                    'Inventory and business management for retailers and wholesalers.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
