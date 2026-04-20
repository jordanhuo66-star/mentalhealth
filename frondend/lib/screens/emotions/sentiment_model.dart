// lib/models/sentiment_models.dart

class DiaryEntry {
  final String title;
  final String content;
  final String mood;
  final String date; // ISO 格式日期字符串

  DiaryEntry({
    required this.title,
    required this.content,
    required this.mood,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'content': content,
    'mood': mood,
    'date': date,
  };
}

class EmotionScore {
  final String emotion;
  final double score;
  final String description;

  EmotionScore({
    required this.emotion,
    required this.score,
    required this.description,
  });

  factory EmotionScore.fromJson(Map<String, dynamic> json) {
    return EmotionScore(
      emotion: json['emotion'] ?? '',
      score: (json['score'] ?? 0.0).toDouble(),
      description: json['description'] ?? '',
    );
  }
}

class SentimentResult {
  final String date;
  final String primaryEmotion;
  final List<EmotionScore> emotionScores;
  final String summary;
  final double confidence;

  SentimentResult({
    required this.date,
    required this.primaryEmotion,
    required this.emotionScores,
    required this.summary,
    required this.confidence,
  });

  factory SentimentResult.fromJson(Map<String, dynamic> json) {
    var emotionScoresList = json['emotion_scores'] as List? ?? [];
    List<EmotionScore> emotionScores = emotionScoresList
        .map((score) => EmotionScore.fromJson(score))
        .toList();

    return SentimentResult(
      date: json['date'] ?? '',
      primaryEmotion: json['primary_emotion'] ?? '',
      emotionScores: emotionScores,
      summary: json['summary'] ?? '',
      confidence: (json['confidence'] ?? 0.0).toDouble(),
    );
  }
}

class SentimentAnalysisResponse {
  final String status;
  final List<SentimentResult> results;
  final String overallTrend;
  final List<String> recommendations;

  SentimentAnalysisResponse({
    required this.status,
    required this.results,
    required this.overallTrend,
    required this.recommendations,
  });

  factory SentimentAnalysisResponse.fromJson(Map<String, dynamic> json) {
    var resultsList = json['results'] as List? ?? [];
    List<SentimentResult> results = resultsList
        .map((result) => SentimentResult.fromJson(result))
        .toList();

    var recommendationsList = json['recommendations'] as List? ?? [];
    List<String> recommendations = recommendationsList
        .map((rec) => rec.toString())
        .toList();

    return SentimentAnalysisResponse(
      status: json['status'] ?? 'error',
      results: results,
      overallTrend: json['overall_trend'] ?? '',
      recommendations: recommendations,
    );
  }
}