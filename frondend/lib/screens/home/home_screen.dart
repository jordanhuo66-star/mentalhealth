import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:frondend/screens/diary/home_diary.dart';
import 'package:frondend/screens/setting/setting_screen.dart';
import 'package:frondend/screens/emotions/emotion_screen.dart';
import 'package:frondend/screens/diary/diary_screen.dart';
import 'package:frondend/screens/chat/chat_screen.dart';
import 'package:frondend/screens/chat/chat_home_screen.dart';

/// Home 主页面
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // 页面列表 - 添加了 Diary Notes 页面
  final List<Widget> _pages = <Widget>[
    const HomeBody(), // 首页
    const ChatHomeScreen(),
    const HomeDiary(), 
    const SentimentAnalysisPage(),
    const ProfileSettingsScreen(),
  ];

  // 切换页面
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      appBar: _buildAppBar(),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: _pages[_selectedIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 1,
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          selectedItemColor: const Color(0xFF667EEA),
          unselectedItemColor: Colors.grey.shade600,
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          onTap: _onItemTapped,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: "Home",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline),
              activeIcon: Icon(Icons.chat_bubble),
              label: "Chat",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.book_outlined),
              activeIcon: Icon(Icons.book),
              label: "Notes",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart),
              label: "Mood",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: "Profile",
            ),
          ],
        ),
      ),
    );
  }

  // 构建不同页面的 AppBar
  AppBar? _buildAppBar() {
    switch (_selectedIndex) {
      case 0: // Home 页面
        return AppBar(
          elevation: 0,
          title: const Text(
            "MindCare",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          foregroundColor: const Color(0xFF2D3748),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          automaticallyImplyLeading: false, // Home 页面不显示返回按钮
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () {
                _showNotificationDialog(context);
              },
            ),
          ],
        );
      case 1: // Chat 页面
        return AppBar(
          title: const Text("AI ChatBot"),
          backgroundColor: const Color(0xFF9F7AEA),
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              setState(() {
                _selectedIndex = 0; // 返回到 Home 页面
              });
            },
          ),
        );
      case 2: // Diary Notes 页面
        return AppBar(
          title: const Text("Diary Notes"),
          backgroundColor: const Color(0xFFFF9800),
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              setState(() {
                _selectedIndex = 0; // 返回到 Home 页面
              });
            },
          ),
        );
      case 3: // Mood 页面
        return AppBar(
          title: const Text("Mood Tracker"),
          backgroundColor: const Color(0xFF38B2AC),
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              setState(() {
                _selectedIndex = 0; // 返回到 Home 页面
              });
            },
          ),
        );
      case 4: // Profile 页面
        return AppBar(
          title: const Text("Profile & Settings"),
          backgroundColor: const Color(0xFF68D391),
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              setState(() {
                _selectedIndex = 0; // 返回到 Home 页面
              });
            },
          ),
        );
      default:
        return null;
    }
  }

  void _showNotificationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.notifications, color: Color(0xFF667EEA)),
              SizedBox(width: 8),
              Text("Notifications"),
            ],
          ),
          content: const Text("You have no new notifications."),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }
}

/// Home 页面 Body
class HomeBody extends StatelessWidget {
  const HomeBody({super.key});

  @override
  Widget build(BuildContext context) {
    final String userName = FirebaseAuth.instance.currentUser?.displayName ?? "Friend"; 
    
    // Rotating daily quotes
    final List<String> quotes = [
      "Every day may not be good... but there's something good in every day.",
      "Be kind to your mind.",
      "Your mental health is a priority. Your happiness is an essential.",
      "Healing isn't linear, and that's completely okay.",
      "You don't have to control your thoughts. You just have to stop letting them control you.",
      "Breathe. It's just a bad day, not a bad life.",
      "Small steps are still steps.",
    ];
    // Use day of year to determine the quote so it stays the same all day
    final int dayOfYear = int.parse(DateFormat("D").format(DateTime.now()));
    final String dailyQuote = quotes[dayOfYear % quotes.length];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部欢迎区
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF667EEA).withOpacity(0.3),
                  spreadRadius: 2,
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const CircleAvatar(
                    radius: 28,
                    backgroundImage: AssetImage("assets/avatar.png"),
                    backgroundColor: Color(0xFFF0F0F0),
                    child: Icon(Icons.person, size: 30, color: Colors.grey), // 备用图标
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Welcome back,",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        userName,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 每日提示语
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.lightbulb, color: Color(0xFFED8936)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Daily Inspiration",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dailyQuote,
                        style: const TextStyle(
                          fontSize: 16,
                          fontStyle: FontStyle.italic,
                          color: Color(0xFF2D3748),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),

          const Text(
            "How are you feeling today?",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2D3748),
            ),
          ),
          const SizedBox(height: 20),

          // 情绪快速选择
          _buildMoodSelector(context),
          const SizedBox(height: 30),

          const Text(
            "Explore Features",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2D3748),
            ),
          ),
          const SizedBox(height: 16),

          // 功能按钮网格
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.1,
            children: [
            _buildFeatureCard(
              context,
              icon: Icons.chat_bubble_outline,
              label: "AI ChatBot",
              subtitle: "Chat for support",
              color: const Color(0xFF9F7AEA),
              onTap: () => _navigateToChat(context),
            ),
            _buildFeatureCard(
              context,
              icon: Icons.edit_note_outlined,
              label: "Diary",
              subtitle: "Write your thoughts",
              color: const Color(0xFF667EEA),
              onTap: () => _navigateToDiary(context),
            ),
            _buildFeatureCard(
              context,
              icon: Icons.show_chart,
              label: "Mood Tracker",
              subtitle: "Track your emotions",
              color: const Color(0xFF38B2AC),
              onTap: () => _navigateToMoodTracker(context),
            ),
                        _buildFeatureCard(
              context,
              icon: Icons.person_outline,
              label: "Profile",
              subtitle: "View your profile",
              color: const Color(0xFF68D391),
              onTap: () => _navigateToProfile(context),
            ),
          ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildMoodSelector(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildMoodButton(context, "😊", "Great", const Color(0xFF68D391)),
          _buildMoodButton(context, "😌", "Good", const Color(0xFF4FD1C7)),
          _buildMoodButton(context, "😐", "Okay", const Color(0xFFED8936)),
          _buildMoodButton(context, "😔", "Low", const Color(0xFFFC8181)),
          _buildMoodButton(context, "😢", "Sad", const Color(0xFF9F7AEA)),
        ],
      ),
    );
  }

  Widget _buildMoodButton(BuildContext context, String emoji, String label, Color color) {
    return GestureDetector(
      onTap: () {
        // Navigate to diary with selected mood
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NewDiary(
              existingDiary: {'mood': label},
            ),
          ),
        );
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// 功能按钮组件
  Widget _buildFeatureCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.2),
              spreadRadius: 1,
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // 导航方法 - 使用 push 来导航，这样其他页面会有返回按钮
  void _navigateToDiary(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NewDiary()),
    );
  }

  void _navigateToProfile(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileSettingsScreen()),
    );
  }

  void _navigateToMoodTracker(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SentimentAnalysisPage()),
    );
  }

  void _navigateToChat(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ChatBotScreen()),
    );
  }
}