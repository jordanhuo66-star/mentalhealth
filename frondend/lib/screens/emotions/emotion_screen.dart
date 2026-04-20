// lib/pages/sentiment_analysis_page.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:frondend/services/api_service.dart';
import 'package:frondend/screens/emotions/sentiment_model.dart';
import 'package:frondend/screens/emotions/sentiment_service.dart';
import 'package:intl/intl.dart';

class SentimentAnalysisPage extends StatefulWidget {
  const SentimentAnalysisPage({super.key});

  @override
  State<SentimentAnalysisPage> createState() => _SentimentAnalysisPageState();
}

class _SentimentAnalysisPageState extends State<SentimentAnalysisPage> {
  bool _isLoading = false;
  SentimentAnalysisResponse? _analysisResult;
  String? _errorMessage;
  int _selectedDays = 7; // 默认分析最近30天

  @override
  void initState() {
    super.initState();
    _performAnalysis();
  }

  Future<void> _performAnalysis() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 检查后端健康状态
      bool backendHealthy = await SentimentService.checkBackendHealth();
      if (!backendHealthy) {
        throw Exception('后端服务不可用，请稍后再试');
      }

      // 获取用户日记
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('用户未登录');
      }

      // 获取用户日记 (从 PostgreSQL)
      final allDiaries = await ApiService.getDiaries(user.uid);

      final cutoffDate = DateTime.now().subtract(Duration(days: _selectedDays));
      
      List<DiaryEntry> entries = [];
      for (var data in allDiaries) {
        final date = DateTime.parse(data['date']);
        if (date.isAfter(cutoffDate)) {
          entries.add(DiaryEntry(
            title: data['title'] ?? '',
            content: data['content'] ?? '',
            mood: data['mood'] ?? '',
            date: data['date'], // Already an ISO string
          ));
        }
      }

      if (entries.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'No diary entries found in the last $_selectedDays days';
        });
        return;
      }

      // 调用情绪分析API
      final analysisResult = await SentimentService.analyzeSentiment(entries);

      if (mounted) {
        setState(() {
          _isLoading = false;
          _analysisResult = analysisResult;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

@override
Widget build(BuildContext context) {
  return Column(
    children: [
      // 顶部控制栏
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // 天数选择器
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.deepPurple),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: _selectedDays,
                  icon: const Icon(Icons.arrow_drop_down, color: Colors.deepPurple),
                  style: const TextStyle(color: Colors.deepPurple, fontSize: 14),
                  onChanged: (days) {
                    if (days != null) {
                      setState(() => _selectedDays = days);
                    }
                  },
                  items: const [
                    DropdownMenuItem(value: 7, child: Text('recent 7 days')),
                    DropdownMenuItem(value: 30, child: Text('recent 30 days')),
                    DropdownMenuItem(value: 90, child: Text('recent 90 days')),
                  ],
                ),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),

      // 主体内容
      Expanded(child: _buildBody()),
    ],
  );
}


  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Analyzing your sentiment data...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _performAnalysis,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_analysisResult == null || _analysisResult!.results.isEmpty) {
      return const Center(
        child: Text('No analysis results yet'),
      );
    }

    return RefreshIndicator(
      onRefresh: _performAnalysis,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildOverallTrend(),
            const SizedBox(height: 20),
            _buildEmotionTrendChart(),
            const SizedBox(height: 20),
            _buildEmotionDistributionChart(),
            const SizedBox(height: 20),
            _buildRecommendations(),
            const SizedBox(height: 20),
            _buildDetailedResults(),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallTrend() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Overall trend',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _analysisResult!.overallTrend,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmotionTrendChart() {
  if (_analysisResult!.results.isEmpty) return const SizedBox();

  // 反转结果列表以确保日期顺序正确
  List<SentimentResult> reversedResults = 
      List<SentimentResult>.from(_analysisResult!.results.reversed);

  // 准备图表数据
  List<FlSpot> spots = [];
  Map<String, double> emotionValues = {
    'joy': 5,
    'happy': 5,
    'love': 5,
    'relief': 4.5,
    'peace': 4,
    'calm': 4,
    'content': 4,
    'neutral': 3,
    'surprise': 3.5,
    'nostalgia': 3.5,
    'bittersweet': 3,
    'melancholy': 2,
    'fear': 2,
    'anxious': 2,
    'sadness': 1,
    'sad': 1,
    'angry': 1,
    'anger': 1,
  };

  for (int i = 0; i < reversedResults.length; i++) {
    final result = reversedResults[i];
    double emotionValue = emotionValues[result.primaryEmotion.toLowerCase()] ?? 3;
    spots.add(FlSpot(i.toDouble(), emotionValue));
  }

  return Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sentiment Trend Chart',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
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
                        switch (value.toInt()) {
                          case 1: return const Text('-2');
                          case 2: return const Text('-1');
                          case 3: return const Text('0');
                          case 4: return const Text('1');
                          case 5: return const Text('2');
                          default: return const Text('');
                        }
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() < reversedResults.length) {
                          final result = reversedResults[value.toInt()];
                          final date = DateTime.parse(result.date);
                          return Text(DateFormat('M/d').format(date));
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: true),
                minX: 0,
                maxX: spots.length.toDouble() - 1,
                minY: 0,
                maxY: 6,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: Colors.blue,
                    barWidth: 3,
                    dotData: FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.blue.withOpacity(0.3),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildEmotionDistributionChart() {
    if (_analysisResult!.results.isEmpty) return const SizedBox();

    // 统计情绪分布
    Map<String, int> emotionCount = {};
    for (var result in _analysisResult!.results) {
      emotionCount[result.primaryEmotion] = (emotionCount[result.primaryEmotion] ?? 0) + 1;
    }

    List<PieChartSectionData> sections = [];
    List<Color> colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.red,
      Colors.purple,
      Colors.teal,
      Colors.pink,
    ];

    int colorIndex = 0;
    emotionCount.forEach((emotion, count) {
      sections.add(
        PieChartSectionData(
          color: colors[colorIndex % colors.length],
          value: count.toDouble(),
          title: '$emotion\n$count',
          radius: 100,
          titleStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
      colorIndex++;
    });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Emotion distribution',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 0,
                  sectionsSpace: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendations() {
    if (_analysisResult!.recommendations.isEmpty) return const SizedBox();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Personalized recommendations',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...(_analysisResult!.recommendations.map((recommendation) => 
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb, size: 16, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(child: Text(recommendation)),
                  ],
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailedResults() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detailed analysis results',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...(_analysisResult!.results.map((result) => 
              ExpansionTile(
                title: Text(
                  '${DateFormat('yyyy-MM-dd').format(DateTime.parse(result.date))} - ${result.primaryEmotion}',
                ),
                subtitle: Text(result.summary),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Confidence: ${(result.confidence * 100).toStringAsFixed(1)}%',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Sentiment score:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        ...(result.emotionScores.map((score) => 
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 60,
                                  child: Text(score.emotion),
                                ),
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value: score.score,
                                    backgroundColor: Colors.grey[300],
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      _getEmotionColor(score.emotion),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('${(score.score * 100).toStringAsFixed(0)}%'),
                              ],
                            ),
                          ),
                        )),
                      ],
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Color _getEmotionColor(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'joy':
      case 'happy':
      case 'love':
        return Colors.green;
      case 'relief':
      case 'peace':
      case 'calm':
      case 'content':
        return Colors.teal;
      case 'surprise':
        return Colors.amber;
      case 'nostalgia':
      case 'bittersweet':
        return Colors.purple;
      case 'melancholy':
      case 'sadness':
      case 'sad':
      case '悲伤':
        return Colors.blue;
      case 'fear':
      case 'anxious':
      case '焦虑':
        return Colors.orange;
      case 'anger':
      case 'angry':
      case '愤怒':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }
}

