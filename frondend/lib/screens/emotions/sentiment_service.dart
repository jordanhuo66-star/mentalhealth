import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:frondend/screens/emotions/sentiment_model.dart';
import 'package:frondend/config.dart'; // 导入 AppConfig

class SentimentService {

  static String get baseUrl => AppConfig.baseUrl;

  static Future<SentimentAnalysisResponse> analyzeSentiment(List<DiaryEntry> entries) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/analyze-sentiment'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'diary_entries': entries.map((entry) => entry.toJson()).toList(),
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return SentimentAnalysisResponse.fromJson(responseData);
      } else {
        throw Exception('Analysis failed: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  static Future<bool> checkBackendHealth() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/health'),
        headers: {
          'Content-Type': 'application/json',
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
