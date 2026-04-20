import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/services/api_service.dart';

class DiaryProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _diaries = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Map<String, dynamic>> get diaries => _diaries;
  int get totalDiaries => _diaries.length;

  Future<void> fetchDiaries() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _diaries = await ApiService.getDiaries(user.uid);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshDiaries() async {
    await fetchDiaries();
  }

  /// Get diaries filtered to today only
  List<Map<String, dynamic>> get todayDiaries {
    final today = DateTime.now();
    return _diaries.where((d) {
      final date = DateTime.parse(d['date']);
      return date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;
    }).toList();
  }
}
