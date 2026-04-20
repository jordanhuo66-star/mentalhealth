import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:frondend/services/api_service.dart';
import 'diary_screen.dart';
import 'diary_history.dart';

class HomeDiary extends StatefulWidget {
  const HomeDiary({super.key});

  @override
  State<HomeDiary> createState() => _HomeDiaryState();
}

class _HomeDiaryState extends State<HomeDiary> with SingleTickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  String _greeting = '';
  List<Map<String, dynamic>> todayDiaries = []; // Changed to list to support multiple entries

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
    _setGreeting();
    _syncAndLoad();
  }

  Future<void> _syncAndLoad() async {
    final user = _auth.currentUser;
    if (user != null) {
      // Sync user to PostgreSQL if they exist in Firebase but not in PG
      try {
        await ApiService.syncUser(user.uid, user.email ?? '', user.displayName);
      } catch (e) {
        debugPrint('User sync failed: $e');
      }
    }
    await _loadTodayDiaries();
  }

  void _setGreeting() {
    final now = DateTime.now(); 
    final hour = now.hour;

    if (hour < 12) {
      _greeting = 'Good Morning';
    } else if (hour < 18) {
      _greeting = 'Good Afternoon';
    } else {
      _greeting = 'Good Evening';
    }
  }

  // Modified to load all diaries for today from PostgreSQL
  Future<void> _loadTodayDiaries() async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        final allDiaries = await ApiService.getDiaries(user.uid);
        
        final today = DateTime.now();
        List<Map<String, dynamic>> diaries = [];
        for (var data in allDiaries) {
          final date = DateTime.parse(data['date']);
          if (date.year == today.year && 
              date.month == today.month && 
              date.day == today.day) {
            diaries.add(data);
          }
        }

        setState(() {
          todayDiaries = diaries;
        });
      } catch (e) {
        debugPrint('Error loading today diaries from PostgreSQL: $e');
      }
    }
  }

  String _getMoodEmoji(String? mood) {
    switch (mood?.toLowerCase()) {
      case 'happy':
        return '😊';
      case 'sad':
        return '😢';
      case 'excited':
        return '🎉';
      case 'calm':
        return '😌';
      case 'angry':
        return '😠';
      case 'loved':
        return '🥰';
      case 'anxious':
        return '😰';
      case 'thoughtful':
        return '🤔';
      default:
        return '📝';
    }
  }

  // Widget to build individual diary entry card
  Widget _buildDiaryCard(Map<String, dynamic> diary, int index) {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NewDiary(
              existingDiary: diary,
            ),
          ),
        );
        if (result == true) {
          _loadTodayDiaries();
        }
      },
      child: Container(
        margin: EdgeInsets.only(bottom: index < todayDiaries.length - 1 ? 15 : 0),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.orange.shade50,
              Colors.deepOrange.shade50,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.orange.shade200,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  _getMoodEmoji(diary['mood']),
                  style: const TextStyle(fontSize: 32),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        diary['title'] ?? 'No Title',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange.shade700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Text(
                            'Mood: ${diary['mood'] ?? 'Not recorded'}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.deepOrange.shade500,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '• ${DateFormat('HH:mm').format(DateTime.parse(diary['date']))}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (diary['content'] != null) ...[
              const SizedBox(height: 10),
              Text(
                diary['content'],
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.orange.shade100,
              Colors.deepOrange.shade100,
              Colors.orange.shade50,
            ],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepOrange.shade800,
                            ),
                          ),
                          Text(
                            user?.displayName ?? user?.email?.split('@')[0] ?? 'Friend',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.deepOrange.shade600,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Colors.orange.shade300, Colors.deepOrange.shade300],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.orange.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 25,
                          backgroundColor: Colors.transparent,
                          child: Text(
                            (user?.displayName ?? user?.email ?? 'U')[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),

                  // Today's Date Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withOpacity(0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          color: Colors.deepOrange.shade400,
                          size: 28,
                        ),
                        const SizedBox(width: 15),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat('yyyy-MM-dd').format(DateTime.now()),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange.shade700,
                              ),
                            ),
                            Text(
                              DateFormat('EEEE').format(DateTime.now()),
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.deepOrange.shade500,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.deepOrange.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${todayDiaries.length} entries',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepOrange.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),

                  // Today's Diary Entries
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Today's Entries",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange.shade700,
                        ),
                      ),
                      if (todayDiaries.isNotEmpty)
                        Text(
                          "${todayDiaries.length} ${todayDiaries.length == 1 ? 'entry' : 'entries'}",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.deepOrange.shade500,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 15),

                  // Display today's entries or empty state
                  Expanded(
                    child: todayDiaries.isNotEmpty
                        ? ListView.builder(
                            itemCount: todayDiaries.length,
                            itemBuilder: (context, index) {
                              return _buildDiaryCard(todayDiaries[index], index);
                            },
                          )
                        : Center(
                            child: Container(
                              padding: const EdgeInsets.all(30),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.orange.shade100,
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit_note,
                                    color: Colors.orange.shade300,
                                    size: 48,
                                  ),
                                  const SizedBox(height: 15),
                                  Text(
                                    "No entries today",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.deepOrange.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    "Start writing your first entry",
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.deepOrange.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),

                  const SizedBox(height: 20),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            // Always create a new diary (no existing diary passed)
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const NewDiary(), // Removed existingDiary parameter
                              ),
                            );
                            if (result == true) {
                              _loadTodayDiaries();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange.shade400,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            elevation: 5,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.add_circle_outline, color: Colors.white),
                              SizedBox(width: 8),
                              Text(
                                'New Entry',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const DiaryHistory(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange.shade600,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            elevation: 5,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.history, color: Colors.white),
                              SizedBox(width: 8),
                              Text(
                                'View History',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}