import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frondend/screens/chat/chat_history.dart';
import 'package:frondend/screens/chat/chat_screen.dart';
import 'package:frondend/providers/chat_provider.dart';

class ChatHomeScreen extends StatefulWidget {
  const ChatHomeScreen({super.key});

  @override
  State<ChatHomeScreen> createState() => _ChatHomeScreenState();
}

class _ChatHomeScreenState extends State<ChatHomeScreen> {
  @override
  void initState() {
    super.initState();
    // Use addPostFrameCallback to delay fetch until after first render
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ChatProvider>(context, listen: false).fetchSessions();
    });
  }

  void _navigateToChat() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ChatBotScreen()),
    ).then((_) {
      // Refresh sessions when returning from chat
      Provider.of<ChatProvider>(context, listen: false).refreshSessions();
    });
  }

  void _navigateToHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ChatHistoryScreen()),
    ).then((_) {
      // Refresh sessions when returning from history (in case user deleted some)
      Provider.of<ChatProvider>(context, listen: false).refreshSessions();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color.fromARGB(192, 102, 126, 234), Color.fromARGB(190, 118, 75, 162)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Welcome Back 👋",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),

                // Consumer for Provider State
                Consumer<ChatProvider>(
                  builder: (context, chatProvider, child) {
                    if (chatProvider.errorMessage != null) {
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withOpacity(0.8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          "Failed to load stats: ${chatProvider.errorMessage}",
                          style: const TextStyle(color: Colors.white),
                        ),
                      );
                    }

                    return Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            "Chat Sessions",
                            chatProvider.isLoading ? "..." : chatProvider.totalSessions.toString(),
                            Icons.chat_bubble_outline,
                            const Color(0xFF68D391),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildStatCard(
                            "Messages",
                            chatProvider.isLoading ? "..." : chatProvider.totalMessages.toString(),
                            Icons.message,
                            const Color(0xFF4FD1C7),
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 40),

                _buildMainButton(
                  title: "Start New Chat",
                  subtitle: "Begin a conversation with AI",
                  icon: Icons.psychology,
                  gradientColors: const [Color(0xFF68D391), Color(0xFF38B2AC)],
                  onTap: _navigateToChat,
                ),

                const SizedBox(height: 20),

                _buildMainButton(
                  title: "Chat History",
                  subtitle: "View your conversation history",
                  icon: Icons.history,
                  gradientColors: const [Color(0xFF9F7AEA), Color(0xFF805AD5)],
                  onTap: _navigateToHistory,
                ),

                const SizedBox(height: 40),

                Center(
                  child: Text(
                    "Your conversations are private & secure 🔒",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withOpacity(0.8),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: gradientColors.first.withOpacity(0.35),
                spreadRadius: 2,
                blurRadius: 25,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Icon(icon, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.85),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios,
                  color: Colors.white.withOpacity(0.8), size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
