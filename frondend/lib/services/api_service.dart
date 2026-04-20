import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:frondend/config.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ApiService {
  static final String baseUrl = AppConfig.baseUrl;
  static const Duration _timeout = Duration(seconds: 15);

  // Helper method to get headers dynamically with the Firebase Token
  static Future<Map<String, String>> _getHeaders() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // --- User Sync ---
  static Future<void> syncUser(String uid, String email, String? name) async {
    final url = Uri.parse('$baseUrl/users');
    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode({
        'firebase_uid': uid,
        'email': email,
        'name': name,
      }),
    ).timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Failed to sync user: ${response.statusCode}');
    }
  }

  // --- Diary Operations ---
  static Future<List<Map<String, dynamic>>> getDiaries(String uid) async {
    final url = Uri.parse('$baseUrl/diaries');
    final response = await http.get(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    throw Exception('Failed to load diaries: ${response.statusCode}');
  }

  static Future<Map<String, dynamic>> createDiary(String uid, Map<String, dynamic> diaryData) async {
    final url = Uri.parse('$baseUrl/diaries');
    
    // Convert DateTime to ISO string for Pydantic
    final data = Map<String, dynamic>.from(diaryData);
    if (data['date'] is DateTime) {
      data['date'] = (data['date'] as DateTime).toIso8601String();
    }

    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode(data),
    ).timeout(_timeout);
    
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to create diary: ${response.body}');
  }

  static Future<Map<String, dynamic>> updateDiary(int diaryId, String uid, Map<String, dynamic> diaryData) async {
    final url = Uri.parse('$baseUrl/diaries/$diaryId');
    
    final data = Map<String, dynamic>.from(diaryData);
    if (data['date'] is DateTime) {
      data['date'] = (data['date'] as DateTime).toIso8601String();
    }

    final response = await http.put(
      url,
      headers: await _getHeaders(),
      body: jsonEncode(data),
    ).timeout(_timeout);
    
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to update diary: ${response.body}');
  }

  static Future<void> deleteDiary(int diaryId, String uid) async {
    final url = Uri.parse('$baseUrl/diaries/$diaryId');
    final response = await http.delete(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Failed to delete diary: ${response.body}');
    }
  }

  // --- Chat Operations ---
  static Future<void> saveChatMessage({
    required String uid,
    required String sender,
    required String text,
    required DateTime timestamp,
    bool isWelcome = false,
    bool isError = false,
  }) async {
    final sessionDate = DateFormat('yyyy-MM-dd').format(timestamp);
    final url = Uri.parse('$baseUrl/chat/save?session_date=$sessionDate');
    
    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode({
        'sender': sender,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
        'is_welcome': isWelcome,
        'is_error': isError,
      }),
    ).timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Failed to save chat message: ${response.statusCode}');
    }
  }

  static Future<List<Map<String, dynamic>>> getChatHistory(String uid, DateTime date) async {
    final sessionDate = DateFormat('yyyy-MM-dd').format(date);
    final url = Uri.parse('$baseUrl/chat/history?session_date=$sessionDate');
    
    final response = await http.get(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    throw Exception('Failed to load chat history: ${response.statusCode}');
  }

  // Get all chat sessions
  static Future<List<Map<String, dynamic>>> getChatSessions(String uid) async {
    final url = Uri.parse('$baseUrl/chat/sessions');
    final response = await http.get(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    throw Exception('Failed to load chat sessions: ${response.statusCode}');
  }

  // Delete chat session
  static Future<void> deleteChatSession(int sessionId, String uid) async {
    final url = Uri.parse('$baseUrl/chat/sessions/$sessionId');
    final response = await http.delete(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Failed to delete chat session: ${response.body}');
    }
  }

  // Get messages for a specific session
  static Future<List<Map<String, dynamic>>> getSessionMessages(int sessionId, String uid) async {
    final url = Uri.parse('$baseUrl/chat/messages/$sessionId');
    final response = await http.get(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    throw Exception('Failed to load session messages: ${response.statusCode}');
  }
}
