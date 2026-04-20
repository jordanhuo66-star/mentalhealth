// emotion_chart_page.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class EmotionChartPage extends StatefulWidget {
  const EmotionChartPage({super.key});
  @override
  _EmotionChartPageState createState() => _EmotionChartPageState();
}

class _EmotionChartPageState extends State<EmotionChartPage>
    with SingleTickerProviderStateMixin {
  
  late TabController _tabController;
  List<EmotionDataPoint> _chatEmotions = [];
  List<EmotionDataPoint> _diaryEmotions = [];
  bool _isLoading = false;
  Map<String, dynamic>? _trendSummary;
  int _selectedDays = 30;
  
  // 情绪颜色映射
  final Map<String, Color> _emotionColors = {
    '开心': Colors.yellow[700]!,
    '悲伤': Colors.blue[700]!,
    '焦虑': Colors.orange[700]!,
    '愤怒': Colors.red[700]!,
    '平静': Colors.green[700]!,
    '兴奋': Colors.purple[700]!,
    '沮丧': Colors.indigo[700]!,
    '恐惧': Colors.grey[700]!,
    '惊讶': Colors.pink[700]!,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadEmotionData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadEmotionData() async {
    setState(() => _isLoading = true);
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final response = await http.get(
        Uri.parse('http://your-backend-url/emotion_trends/${user.uid}?days=$_selectedDays&type=both'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['success']) {
          final emotionData = data['emotion_data'] as List;
          
          setState(() {
            _chatEmotions = emotionData
                .where((item) => item['type'] == 'chat')
                .map((item) => EmotionDataPoint.fromJson(item))
                .toList();
            
            _diaryEmotions = emotionData
                .where((item) => item['type'] == 'diary')
                .map((item) => EmotionDataPoint.fromJson(item))
                .toList();
            
            _trendSummary = data['trend_summary'];
          });
        }
      }
    } catch (e) {
      print('加载情绪数据失败: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('加载数据失败: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 顶部控制栏
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // 天数选择器
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.deepPurple),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _selectedDays,
                    icon: Icon(Icons.arrow_drop_down, color: Colors.deepPurple),
                    style: TextStyle(color: Colors.deepPurple, fontSize: 14),
                    onChanged: (days) {
                      if (days != null) {
                        setState(() => _selectedDays = days);
                        _loadEmotionData();
                      }
                    },
                    items: [
                      DropdownMenuItem(value: 7, child: Text('最近7天')),
                      DropdownMenuItem(value: 30, child: Text('最近30天')),
                      DropdownMenuItem(value: 90, child: Text('最近90天')),
                    ],
                  ),
                ),
              ),
              Spacer(),
              // 刷新按钮
              IconButton(
                onPressed: _loadEmotionData,
                icon: Icon(Icons.refresh, color: Colors.deepPurple),
                tooltip: '刷新数据',
              ),
            ],
          ),
        ),
        
        // Tab标签栏
        Container(
          color: Colors.deepPurple,
          child: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            tabs: [
              Tab(
                icon: Icon(Icons.chat_bubble_outline, size: 20),
                text: '聊天情绪',
              ),
              Tab(
                icon: Icon(Icons.book_outlined, size: 20),
                text: '日记情绪',
              ),
              Tab(
                icon: Icon(Icons.analytics_outlined, size: 20),
                text: '综合分析',
              ),
            ],
          ),
        ),
        
        // 主要内容区域
        Expanded(
          child: _isLoading
              ? Center(child: CircularProgressIndicator(color: Colors.deepPurple))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildEmotionChart(_chatEmotions, '聊天情绪趋势'),
                    _buildEmotionChart(_diaryEmotions, '日记情绪趋势'),
                    _buildComprehensiveAnalysis(),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildEmotionChart(List<EmotionDataPoint> emotions, String title) {
    if (emotions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sentiment_neutral, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('暂无${title.contains('聊天') ? '聊天' : '日记'}情绪数据', 
                 style: TextStyle(fontSize: 18, color: Colors.grey)),
            SizedBox(height: 8),
            Text('开始${title.contains('聊天') ? '聊天' : '写日记'}来记录您的情绪吧！', 
                 style: TextStyle(fontSize: 14, color: Colors.grey[600])),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // 数据概览卡片
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildOverviewItem(
                    '总记录',
                    '${emotions.length}',
                    Icons.timeline,
                    Colors.blue,
                  ),
                  _buildOverviewItem(
                    '平均强度',
                    (emotions.map((e) => e.intensity).reduce((a, b) => a + b) / emotions.length).toStringAsFixed(1),
                    Icons.trending_up,
                    Colors.green,
                  ),
                  _buildOverviewItem(
                    '最常见',
                    _getMostCommonEmotion(emotions),
                    Icons.favorite,
                    _emotionColors[_getMostCommonEmotion(emotions)] ?? Colors.grey,
                  ),
                ],
              ),
            ),
          ),
          
          SizedBox(height: 16),
          
          // 情绪强度折线图
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.show_chart, color: Colors.deepPurple),
                      SizedBox(width: 8),
                      Text('情绪强度趋势', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  SizedBox(height: 20),
                  SizedBox(
                    height: 200,
                    child: LineChart(
                      LineChartData(
                        gridData: FlGridData(show: true),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              getTitlesWidget: (value, meta) {
                                return Text('${value.toInt()}');
                              },
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                if (value.toInt() >= 0 && value.toInt() < emotions.length) {
                                  final date = emotions[value.toInt()].date;
                                  return Text(DateFormat('MM/dd').format(date));
                                }
                                return Text('');
                              },
                            ),
                          ),
                          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: true),
                        minX: 0,
                        maxX: emotions.length.toDouble() - 1,
                        minY: 0,
                        maxY: 10,
                        lineBarsData: [
                          LineChartBarData(
                            spots: emotions.asMap().entries.map((entry) {
                              return FlSpot(entry.key.toDouble(), entry.value.intensity.toDouble());
                            }).toList(),
                            isCurved: true,
                            color: Colors.deepPurple,
                            barWidth: 3,
                            dotData: FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              color: Colors.deepPurple.withOpacity(0.2),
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
          
          SizedBox(height: 16),
          
          // 情绪分布饼图
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.pie_chart, color: Colors.deepPurple),
                      SizedBox(width: 8),
                      Text('主要情绪分布', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  SizedBox(height: 20),
                  SizedBox(
                    height: 200,
                    child: Row(
                      children: [
                        Expanded(
                          child: PieChart(
                            PieChartData(
                              sections: _buildPieChartSections(emotions),
                              borderData: FlBorderData(show: false),
                              sectionsSpace: 2,
                              centerSpaceRadius: 40,
                            ),
                          ),
                        ),
                        SizedBox(width: 20),
                        _buildLegend(emotions),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          SizedBox(height: 16),
          
          // 情绪详情列表
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.format_list_bulleted, color: Colors.deepPurple),
                      SizedBox(width: 8),
                      Text('最近情绪记录', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  SizedBox(height: 10),
                  ...emotions.take(10).map((emotion) => _buildEmotionTile(emotion)),
                  if (emotions.length > 10)
                    Center(
                      child: TextButton.icon(
                        onPressed: () => _showAllEmotions(emotions),
                        icon: Icon(Icons.visibility),
                        label: Text('查看全部 ${emotions.length} 条记录'),
                        style: TextButton.styleFrom(foregroundColor: Colors.deepPurple),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        SizedBox(height: 8),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }

  String _getMostCommonEmotion(List<EmotionDataPoint> emotions) {
    if (emotions.isEmpty) return '无';
    
    final emotionCounts = <String, int>{};
    for (final emotion in emotions) {
      emotionCounts[emotion.primaryEmotion] = (emotionCounts[emotion.primaryEmotion] ?? 0) + 1;
    }
    
    return emotionCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  Widget _buildComprehensiveAnalysis() {
    if (_trendSummary == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.analytics, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('暂无分析数据', style: TextStyle(fontSize: 18, color: Colors.grey)),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // 综合统计卡片
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.analytics, color: Colors.deepPurple),
                      SizedBox(width: 8),
                      Text('综合情绪分析', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  SizedBox(height: 16),
                  _buildStatItem('最常见情绪', _trendSummary!['most_common_emotion'] ?? '未知'),
                  _buildStatItem('平均情绪强度', '${_trendSummary!['average_intensity']?.toStringAsFixed(1) ?? '0'}/10'),
                  _buildStatItem('分析天数', '${_trendSummary!['total_days_analyzed'] ?? 0} 天'),
                ],
              ),
            ),
          ),
          
          SizedBox(height: 16),
          
          // 情绪倾向分布
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.trending_up, color: Colors.deepPurple),
                      SizedBox(width: 8),
                      Text('情绪倾向分布', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  SizedBox(height: 16),
                  _buildSentimentBar(),
                ],
              ),
            ),
          ),
          
          SizedBox(height: 16),
          
          // 建议卡片
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lightbulb, color: Colors.deepPurple),
                      SizedBox(width: 8),
                      Text('情绪建议', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  SizedBox(height: 16),
                  _buildEmotionAdvice(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 16)),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
        ],
      ),
    );
  }

  Widget _buildSentimentBar() {
    final sentimentDist = _trendSummary!['sentiment_distribution'] as Map<String, dynamic>? ?? {};
    final total = (sentimentDist['positive'] ?? 0) + (sentimentDist['negative'] ?? 0) + (sentimentDist['neutral'] ?? 0);
    
    if (total == 0) return Text('暂无数据');

    return Column(
      children: [
        _buildSentimentItem('积极', sentimentDist['positive'] ?? 0, total, Colors.green),
        _buildSentimentItem('中性', sentimentDist['neutral'] ?? 0, total, Colors.orange),
        _buildSentimentItem('消极', sentimentDist['negative'] ?? 0, total, Colors.red),
      ],
    );
  }

  Widget _buildSentimentItem(String label, int count, int total, Color color) {
    final percentage = total > 0 ? (count / total * 100) : 0;
    
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 60, child: Text(label)),
          Expanded(
            child: LinearProgressIndicator(
              value: percentage / 100,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          SizedBox(width: 10),
          Text('${percentage.toStringAsFixed(1)}%'),
        ],
      ),
    );
  }

  Widget _buildEmotionAdvice() {
    final avgIntensity = _trendSummary!['average_intensity'] ?? 5.0;
    final mostCommon = _trendSummary!['most_common_emotion'] ?? '';
    
    String advice = '';
    
    if (avgIntensity > 7) {
      advice += '• 您的情绪波动较大，建议适当放松，尝试冥想或深呼吸练习。\n';
    } else if (avgIntensity < 3) {
      advice += '• 您的情绪相对平稳，这很好！继续保持积极的生活态度。\n';
    }
    
    switch (mostCommon) {
      case '焦虑':
        advice += '• 最近焦虑情绪较多，建议规律作息，适量运动，必要时寻求专业帮助。\n';
        break;
      case '悲伤':
        advice += '• 悲伤情绪需要关注，多与朋友交流，参加积极的活动。\n';
        break;
      case '开心':
        advice += '• 保持这种积极的状态！继续做让您快乐的事情。\n';
        break;
    }
    
    advice += '• 记得定期记录心情，这有助于更好地了解自己的情绪模式。';
    
    return Text(advice, style: TextStyle(fontSize: 14, height: 1.5));
  }

  List<PieChartSectionData> _buildPieChartSections(List<EmotionDataPoint> emotions) {
    final emotionCounts = <String, int>{};
    
    for (final emotion in emotions) {
      emotionCounts[emotion.primaryEmotion] = (emotionCounts[emotion.primaryEmotion] ?? 0) + 1;
    }
    
    return emotionCounts.entries.map((entry) {
      final percentage = entry.value / emotions.length * 100;
      return PieChartSectionData(
        color: _emotionColors[entry.key] ?? Colors.grey,
        value: entry.value.toDouble(),
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 60,
        titleStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }

  Widget _buildLegend(List<EmotionDataPoint> emotions) {
    final emotionCounts = <String, int>{};
    
    for (final emotion in emotions) {
      emotionCounts[emotion.primaryEmotion] = (emotionCounts[emotion.primaryEmotion] ?? 0) + 1;
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: emotionCounts.entries.map((entry) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: _emotionColors[entry.key] ?? Colors.grey,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 4),
              Text(entry.key, style: TextStyle(fontSize: 12)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmotionTile(EmotionDataPoint emotion) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: _emotionColors[emotion.primaryEmotion] ?? Colors.grey,
            radius: 20,
            child: Text(
              '${emotion.intensity}',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  emotion.primaryEmotion,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  '${DateFormat('MM/dd HH:mm').format(emotion.date)} | ${emotion.contentPreview}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(
            emotion.sentiment == 'positive' 
                ? Icons.sentiment_satisfied 
                : emotion.sentiment == 'negative' 
                    ? Icons.sentiment_dissatisfied 
                    : Icons.sentiment_neutral,
            color: emotion.sentiment == 'positive' 
                ? Colors.green 
                : emotion.sentiment == 'negative' 
                    ? Colors.red 
                    : Colors.orange,
          ),
        ],
      ),
    );
  }

  void _showAllEmotions(List<EmotionDataPoint> emotions) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) => Container(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 16),
              Text('全部情绪记录', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: emotions.length,
                  itemBuilder: (context, index) => _buildEmotionTile(emotions[index]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 情绪数据模型
class EmotionDataPoint {
  final String type; // 'chat' or 'diary'
  final DateTime date;
  final String primaryEmotion;
  final int intensity;
  final String sentiment;
  final String contentPreview;
  final Map<String, double> emotionScores;

  EmotionDataPoint({
    required this.type,
    required this.date,
    required this.primaryEmotion,
    required this.intensity,
    required this.sentiment,
    required this.contentPreview,
    required this.emotionScores,
  });

  factory EmotionDataPoint.fromJson(Map<String, dynamic> json) {
    final analysis = json['emotion_analysis'];
    
    return EmotionDataPoint(
      type: json['type'],
      date: DateTime.parse(json['date']),
      primaryEmotion: analysis['primary_emotion'] ?? '未知',
      intensity: analysis['emotion_intensity'] ?? 5,
      sentiment: analysis['sentiment'] ?? 'neutral',
      contentPreview: json['content_preview'] ?? '',
      emotionScores: Map<String, double>.from(analysis['emotion_scores'] ?? {}),
    );
  }
}

// 情绪分析服务类
class EmotionAnalysisService {
  static const String baseUrl = 'http://your-backend-url'; // 替换为你的后端地址

  // 分析日记情绪
  static Future<Map<String, dynamic>?> analyzeDiary({
    required String diaryId,
    required String content,
    required String userId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/analyze_diary'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'diary_id': diaryId,
          'content': content,
          'user_id': userId,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] ? data['emotion_analysis'] : null;
      }
    } catch (e) {
      print('日记情绪分析失败: $e');
    }
    return null;
  }

  // 获取情绪趋势数据
  static Future<Map<String, dynamic>?> getEmotionTrends({
    required String userId,
    String type = 'both',
    int days = 30,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/emotion_trends/$userId?type=$type&days=$days'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] ? data : null;
      }
    } catch (e) {
      print('获取情绪趋势失败: $e');
    }
    return null;
  }
}