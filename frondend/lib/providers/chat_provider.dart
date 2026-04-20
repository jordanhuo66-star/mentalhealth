import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/services/api_service.dart';

class ChatProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _sessions = [];
  int _totalMessages = 0;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Map<String, dynamic>> get sessions => _sessions;
  int get totalSessions => _sessions.length;
  int get totalMessages => _totalMessages;

  Future<void> fetchSessions() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sessions = await ApiService.getChatSessions(user.uid);
      _totalMessages = 0;
      for (var session in _sessions) {
        _totalMessages += (session['message_count'] as int? ?? 0);
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshSessions() async {
    await fetchSessions();
  }

  Future<void> deleteSession(int sessionId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await ApiService.deleteChatSession(sessionId, user.uid);
      _sessions.removeWhere((s) => s['id'] == sessionId);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }
}
