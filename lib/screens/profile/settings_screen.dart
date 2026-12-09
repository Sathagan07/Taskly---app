import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final NotificationService _notifications = NotificationService();
  bool _remindersEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final enabled = await _notifications.areRemindersEnabled();
    if (mounted) setState(() => _remindersEnabled = enabled);
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_rounded),
              title: const Text('Dark Mode'),
              subtitle: const Text('Switch between Light and Dark themes'),
              value: themeProvider.isDarkMode,
              onChanged: (v) => themeProvider.toggleTheme(v),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.notifications_active_rounded),
              title: const Text('Scheduled Task Reminders'),
              subtitle: const Text('Receive push alerts at task due times'),
              value: _remindersEnabled,
              onChanged: (v) async {
                setState(() => _remindersEnabled = v);
                await _notifications.setRemindersEnabled(v);
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.notification_important_outlined),
              title: const Text('Send Test Notification'),
              subtitle: const Text('Verify Android push notification permissions'),
              onTap: () => _notifications.showInstantTestNotification(),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline_rounded),
              title: Text('Taskly Version'),
              subtitle: Text('1.0.0 • Plan Your Day. Get Things Done.'),
            ),
          ),
        ],
      ),
    );
  }
}
