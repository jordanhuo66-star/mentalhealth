import 'package:flutter/material.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _dailyReminder = true;
  bool _moodAlerts = true;
  bool _weeklySummary = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Notifications"),
        backgroundColor: const Color(0xFFED8936),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16.0),
            child: Text(
              "Push Notifications",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3748),
              ),
            ),
          ),
          SwitchListTile(
            title: const Text("Daily Diary Reminder"),
            subtitle: const Text("Remind me to log my mood every evening"),
            value: _dailyReminder,
            activeColor: const Color(0xFFED8936),
            onChanged: (bool value) {
              setState(() {
                _dailyReminder = value;
              });
            },
          ),
          const Divider(),
          SwitchListTile(
            title: const Text("Mood Alerts"),
            subtitle: const Text("Notify me when significant mood changes are detected"),
            value: _moodAlerts,
            activeColor: const Color(0xFFED8936),
            onChanged: (bool value) {
              setState(() {
                _moodAlerts = value;
              });
            },
          ),
          const Divider(),
          SwitchListTile(
            title: const Text("Weekly Summary"),
            subtitle: const Text("Receive a summary of my emotional trends every week"),
            value: _weeklySummary,
            activeColor: const Color(0xFFED8936),
            onChanged: (bool value) {
              setState(() {
                _weeklySummary = value;
              });
            },
          ),
        ],
      ),
    );
  }
}
