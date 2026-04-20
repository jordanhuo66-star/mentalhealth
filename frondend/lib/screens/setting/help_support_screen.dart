import 'package:flutter/material.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Help & Support"),
        backgroundColor: const Color(0xFF4FD1C7),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF4FD1C7).withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Icon(Icons.headset_mic_rounded, size: 64, color: Color(0xFF4FD1C7)),
                SizedBox(height: 16),
                Text(
                  "How can we help you?",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3748),
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  "Our team is here to support your mental health journey.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF4A5568)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildHelpItem(
            icon: Icons.email_outlined,
            title: "Email Support",
            subtitle: "support@mindcare.com",
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Email client would open here")),
              );
            },
          ),
          const Divider(),
          _buildHelpItem(
            icon: Icons.chat_bubble_outline,
            title: "Live Chat",
            subtitle: "Chat with a support agent (Usually replies in 5m)",
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Live chat connecting...")),
              );
            },
          ),
          const Divider(),
          _buildHelpItem(
            icon: Icons.article_outlined,
            title: "Frequently Asked Questions",
            subtitle: "Find answers to quick questions",
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Opening FAQ article...")),
              );
            },
          ),
          const SizedBox(height: 48),
          const Center(
            child: Text(
              "MindCare v1.0.0",
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: const Color(0xFF4FD1C7)),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}
