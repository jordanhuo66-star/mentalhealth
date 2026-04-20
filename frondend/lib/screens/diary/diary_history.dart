import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:frondend/services/api_service.dart';
import 'diary_screen.dart';

class DiaryHistory extends StatefulWidget {
  const DiaryHistory({super.key});

  @override
  State<DiaryHistory> createState() => _DiaryHistoryState();
}

class _DiaryHistoryState extends State<DiaryHistory> with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<Map<String, dynamic>>> _diaryEvents = {};
  List<Map<String, dynamic>> _selectedDayDiaries = [];
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
    
    _selectedDay = _focusedDay;
    _loadDiaries();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadDiaries() async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        final List<Map<String, dynamic>> diaries = await ApiService.getDiaries(user.uid);
        
        Map<DateTime, List<Map<String, dynamic>>> events = {};
        
        for (var data in diaries) {
          // PostgreSQL returns ISO string, convert to DateTime
          final date = DateTime.parse(data['date']);
          final dateKey = DateTime(date.year, date.month, date.day);
          
          if (events[dateKey] != null) {
            events[dateKey]!.add(data);
          } else {
            events[dateKey] = [data];
          }
        }
        
        setState(() {
          _diaryEvents = events;
          _loadSelectedDayDiaries();
        });
      } catch (e) {
        debugPrint('Error loading diaries from PostgreSQL: $e');
      }
    }
  }

  void _loadSelectedDayDiaries() {
    if (_selectedDay != null) {
      final dateKey = DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day);
      setState(() {
        _selectedDayDiaries = _diaryEvents[dateKey] ?? [];
      });
    }
  }

  List<Map<String, dynamic>> _getEventsForDay(DateTime day) {
    final dateKey = DateTime(day.year, day.month, day.day);
    return _diaryEvents[dateKey] ?? [];
  }

  String _getMoodEmoji(String? mood) {
    switch (mood?.toLowerCase()) {
      case 'happy':
      case '开心':
        return '😊';
      case 'sad':
      case '难过':
        return '😢';
      case 'excited':
      case '兴奋':
        return '🎉';
      case 'calm':
      case '平静':
        return '😌';
      case 'angry':
      case '生气':
        return '😠';
      case 'loved':
      case '被爱':
        return '🥰';
      case 'anxious':
      case '焦虑':
        return '😰';
      case 'thinking':
      case '思考':
        return '🤔';
      default:
        return '📝';
    }
  }

  Color _getMoodColor(String? mood) {
    switch (mood?.toLowerCase()) {
      case 'happy':
      case '开心':
        return Colors.orange.shade400;
      case 'sad':
      case '难过':
        return Colors.blue.shade400;
      case 'excited':
      case '兴奋':
        return Colors.deepOrange.shade400;
      case 'calm':
      case '平静':
        return Colors.green.shade400;
      case 'angry':
      case '生气':
        return Colors.red.shade400;
      case 'loved':
      case '被爱':
        return Colors.pink.shade400;
      case 'anxious':
      case '焦虑':
        return Colors.purple.shade400;
      case 'thinking':
      case '思考':
        return Colors.indigo.shade400;
      default:
        return Colors.grey.shade400;
    }
  }

  Widget _buildDiaryCard(Map<String, dynamic> diary) {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NewDiary(existingDiary: diary),
          ),
        );
        if (result == true) {
          _loadDiaries();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white,
              _getMoodColor(diary['mood']).withOpacity(0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _getMoodColor(diary['mood']).withOpacity(0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: _getMoodColor(diary['mood']).withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getMoodColor(diary['mood']).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _getMoodEmoji(diary['mood']),
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          diary['title'] ?? 'No Title',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 14,
                              color: Colors.grey.shade500,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat('HH:mm').format(
                                DateTime.parse(diary['date']),
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _getMoodColor(diary['mood']).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                diary['mood'] ?? 'Unknown',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _getMoodColor(diary['mood']),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Colors.grey.shade400,
                  ),
                ],
              ),
              if (diary['content'] != null && diary['content'].isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  diary['content'],
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.orange.shade50,
              Colors.deepOrange.shade50,
              Colors.orange.shade100,
            ],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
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
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(
                          Icons.arrow_back_ios,
                          color: Colors.deepOrange.shade700,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Diary History',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange.shade700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),
                
                // Calendar
                Container(
                  margin: const EdgeInsets.all(15),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.orange.withOpacity(0.08),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: TableCalendar(
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.now(),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    selectedDayPredicate: (day) {
                      return isSameDay(_selectedDay, day);
                    },
                    eventLoader: _getEventsForDay,
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    calendarStyle: CalendarStyle(
                      outsideDaysVisible: false,
                      weekendTextStyle: TextStyle(color: Colors.deepOrange.shade600),
                      todayDecoration: BoxDecoration(
                        color: Colors.orange.shade200,
                        shape: BoxShape.circle,
                      ),
                      selectedDecoration: BoxDecoration(
                        color: Colors.deepOrange.shade400,
                        shape: BoxShape.circle,
                      ),
                      markerDecoration: BoxDecoration(
                        color: Colors.orange.shade300,
                        shape: BoxShape.circle,
                      ),
                      markersMaxCount: 1,
                      markerSize: 6,
                      markerMargin: const EdgeInsets.only(top: 8),
                    ),
                    headerStyle: HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange.shade700,
                      ),
                      leftChevronIcon: Icon(
                        Icons.chevron_left,
                        color: Colors.deepOrange.shade600,
                      ),
                      rightChevronIcon: Icon(
                        Icons.chevron_right,
                        color: Colors.deepOrange.shade600,
                      ),
                    ),
                    onDaySelected: (selectedDay, focusedDay) {
                      if (!isSameDay(_selectedDay, selectedDay)) {
                        setState(() {
                          _selectedDay = selectedDay;
                          _focusedDay = focusedDay;
                          _loadSelectedDayDiaries();
                        });
                      }
                    },
                    onFormatChanged: (format) {
                      if (_calendarFormat != format) {
                        setState(() {
                          _calendarFormat = format;
                        });
                      }
                    },
                    onPageChanged: (focusedDay) {
                      _focusedDay = focusedDay;
                    },
                  ),
                ),
                
                // Selected Day Diaries
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                color: Colors.deepOrange.shade600,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _selectedDay != null
                                    ? DateFormat('yyyy/MM/dd').format(_selectedDay!)
                                    : 'Select Date',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepOrange.shade700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.deepOrange.shade100,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${_selectedDayDiaries.length} entries',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.deepOrange.shade600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _selectedDayDiaries.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.note_alt_outlined,
                                        size: 64,
                                        color: Colors.grey.shade300,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No diary entries for this day',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.only(bottom: 20),
                                  itemCount: _selectedDayDiaries.length,
                                  itemBuilder: (context, index) {
                                    return _buildDiaryCard(_selectedDayDiaries[index]);
                                  },
                                ),
                        ),
                      ],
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
}
