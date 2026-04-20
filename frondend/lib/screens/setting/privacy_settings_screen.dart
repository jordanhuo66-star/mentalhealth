import 'package:flutter/material.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  bool _shareAnalytics = false;
  bool _allowPersonalization = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Privacy"),
        backgroundColor: const Color(0xFF9F7AEA), // theme color for Privacy
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16.0),
            child: Text(
              "Data & Permissions",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3748),
              ),
            ),
          ),
          SwitchListTile(
            title: const Text("Personalize App Experience"),
            subtitle: const Text("Allow the app to use your data to provide personalized recommendations."),
            value: _allowPersonalization,
            activeColor: const Color(0xFF9F7AEA),
            onChanged: (bool value) {
              setState(() {
                _allowPersonalization = value;
              });
            },
          ),
          const Divider(),
          SwitchListTile(
            title: const Text("Share Anonymous Analytics"),
            subtitle: const Text("Help us improve the app by sharing anonymous usage data."),
            value: _shareAnalytics,
            activeColor: const Color(0xFF9F7AEA),
            onChanged: (bool value) {
              setState(() {
                _shareAnalytics = value;
              });
            },
          ),
          const SizedBox(height: 32),
          ListTile(
            title: const Text("Clear Local Cache"),
            subtitle: const Text("Free up space on your device."),
            trailing: const Icon(Icons.delete_outline, color: Colors.grey),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Cache cleared successfully")),
              );
            },
          ),
          const Divider(),
          ListTile(
            title: const Text("Export My Data"),
            subtitle: const Text("Download a copy of your diary and chat history."),
            trailing: const Icon(Icons.download_outlined, color: Colors.grey),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Data export request sent to your email")),
              );
            },
          ),
          const Divider(),
          ListTile(
            title: const Text("Delete Account", style: TextStyle(color: Colors.red)),
            subtitle: const Text("Permanently delete your account and all data."),
            trailing: const Icon(Icons.warning_amber_rounded, color: Colors.red),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text("Delete Account"),
                  content: const Text("Are you absolutely sure? This action cannot be undone."),
                  actions: [
                    TextButton(
                      child: const Text("Cancel"),
                      onPressed: () => Navigator.pop(context),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text("Delete", style: TextStyle(color: Colors.white)),
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Account deletion process started")),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
