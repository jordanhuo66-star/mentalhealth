import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/config.dart';
import 'package:frondend/services/api_service.dart';
import 'package:intl/intl.dart';

class ChatBotScreen extends StatefulWidget {
  const ChatBotScreen({super.key});

  @override
  State<ChatBotScreen> createState() => _ChatBotScreenState();
}

class _ChatBotScreenState extends State<ChatBotScreen> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  final ScrollController _scrollController = ScrollController();
  final FocusNode _textFieldFocusNode = FocusNode();
  bool _isLoading = false;
  late AnimationController _fadeController;
  late AnimationController _slideController;

  // Firebase & API
  final FirebaseAuth _auth = FirebaseAuth.instance;
  // Note: Session management moved to ApiService/Backend based on date

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    
    // 初始化聊天会话
    _initializeChat();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _scrollController.dispose();
    _textFieldFocusNode.dispose();
    super.dispose();
  }

  /// 🔥 初始化聊天会话
  Future<void> _initializeChat() async {
    final user = _auth.currentUser;
    if (user != null) {
      // 加载历史聊天记录
      await _loadChatHistory();

      // 如果没有历史记录，添加欢迎消息
      if (_messages.isEmpty) {
        _addWelcomeMessage();
      }

      _fadeController.forward();
    } else {
      // 未登录 → 默认欢迎消息
      _addWelcomeMessage();
      _fadeController.forward();
    }
  }

  /// 🔥 加载历史聊天记录
  Future<void> _loadChatHistory() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final List<Map<String, dynamic>> history = await ApiService.getChatHistory(user.uid, DateTime.now());

      final List<Map<String, dynamic>> loadedMessages = [];
      
      for (var data in history) {
        loadedMessages.add({
          'sender': data['sender'],
          'text': data['text'],
          'timestamp': DateTime.parse(data['timestamp']),
          'isWelcome': data['is_welcome'] ?? false,
          'isError': data['is_error'] ?? false,
          'messageId': data['id'].toString(),
        });
      }

      setState(() {
        _messages.clear();
        _messages.addAll(loadedMessages);
      });

      _scrollToBottom();
    } catch (e) {
      debugPrint('Error loading chat history from PostgreSQL: $e');
    }
  }

  /// 🔥 保存消息到 API
  Future<void> _saveMessageToApi(Map<String, dynamic> message) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await ApiService.saveChatMessage(
        uid: user.uid,
        sender: message['sender'],
        text: message['text'],
        timestamp: message['timestamp'],
        isWelcome: message['isWelcome'] ?? false,
        isError: message['isError'] ?? false,
      );
    } catch (e) {
      debugPrint('Error saving message to PostgreSQL: $e');
    }
  }

  /// Delete the current chat session from backend and clear local messages
  Future<void> _deleteChatSession() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // Get today's session and delete it from backend
      final sessionDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final sessions = await ApiService.getChatSessions(user.uid);
      
      for (var session in sessions) {
        // Find session matching today's date
        final sDate = session['session_date']?.toString().substring(0, 10);
        if (sDate == sessionDate) {
          await ApiService.deleteChatSession(session['id'] as int, user.uid);
          break;
        }
      }

      setState(() {
        _messages.clear();
      });
      _addWelcomeMessage();
    } catch (e) {
      debugPrint('Error clearing chat session: $e');
      // Still clear local messages even if backend fails
      setState(() {
        _messages.clear();
      });
      _addWelcomeMessage();
    }
  }

  void _addWelcomeMessage() {
    final welcomeMessage = {
      "sender": "bot",
      "text": "👋 **Welcome to MindCare AI!**\n\nI'm your mental health companion. I'm here to listen and support whenever you need it.\n\n💫 Feel free to share your thoughts, emotions, or anything that's on your mind. This is a safe space for you.",
      "timestamp": DateTime.now(),
      "isWelcome": true,
    };

    setState(() {
      _messages.add(welcomeMessage);
    });

    // 保存欢迎消息到 API
    _saveMessageToApi(welcomeMessage);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// 🚨 本地敏感词检测（前端）
  bool _checkSensitiveWords(String text) {
    final sensitiveWords = ["自杀", "想死", "割腕", "跳楼", "结束生命", "suicide"];
    final found = sensitiveWords.any(
      (word) => text.toLowerCase().contains(word.toLowerCase()),
    );

    if (found) {
      _showSensitiveWordDialog();
    }
    return found;
  }

  void _showSensitiveWordDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFC8181), Color(0xFFED8936)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(50),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFC8181).withOpacity(0.3),
                    spreadRadius: 2,
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.favorite, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "We Care About You",
                style: TextStyle(
                  fontSize: 18, 
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2D3748),
                ),
              ),
            ),
          ],
        ),
        content: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "I notice you might be going through a difficult time. You're not alone, and your life has value.",
                style: TextStyle(fontSize: 16, height: 1.4, color: Color(0xFF2D3748)),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF667EEA).withOpacity(0.3),
                      spreadRadius: 1,
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Emergency Helplines:",
                      style: TextStyle(
                        fontWeight: FontWeight.w700, 
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.phone, size: 16, color: Colors.white),
                        SizedBox(width: 8),
                        Text("China: 12320", style: TextStyle(fontSize: 14, color: Colors.white)),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.phone, size: 16, color: Colors.white),
                        SizedBox(width: 8),
                        Text("Malaysia: +603-7956 8145", style: TextStyle(fontSize: 14, color: Colors.white)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text(
                "I understand", 
                style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendMessage() async {
    final userMessage = _controller.text.trim();
    if (userMessage.isEmpty) return;

    // 🚨 本地敏感词拦截
    if (_checkSensitiveWords(userMessage)) {
      _controller.clear();
      return;
    }

    // 添加用户消息
    final userMessageData = {
      "sender": "user",
      "text": userMessage,
      "timestamp": DateTime.now(),
    };

    setState(() {
      _messages.add(userMessageData);
      _controller.clear();
      _isLoading = true;
    });

    // 保存用户消息到 API
    _saveMessageToApi(userMessageData);
    _scrollToBottom();

    final url = Uri.parse("${AppConfig.baseUrl}/chat");
    try {
      final token = await _auth.currentUser?.getIdToken();
      final sessionDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
      
      final request = http.Request('POST', url)
        ..headers.addAll({
          "Content-Type": "application/json",
          if (token != null) "Authorization": "Bearer $token",
        })
        ..body = jsonEncode({
          "message": userMessage,
          "session_date": sessionDate,
        });

      final streamedResponse = await http.Client().send(request);

      if (streamedResponse.statusCode == 200) {
        setState(() {
          _isLoading = false; // Hide global loading indicator
        });

        // Initialize bot message placeholder
        final botMessageData = {
          "sender": "bot",
          "text": "",
          "timestamp": DateTime.now(),
        };

        setState(() {
          _messages.add(botMessageData);
        });

        // Consume Server-Sent Events
        final stream = streamedResponse.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter());
            
        await for (var line in stream) {
          if (line.startsWith('data: ')) {
            final dataStr = line.substring(6);
            if (dataStr.isEmpty) continue;

            try {
              final data = jsonDecode(dataStr);
              final String status = data["status"] ?? "ok";
              final String textChunk = data["text"] ?? "";

              if (status == "alert") {
                _showBackendAlertDialog(textChunk);
                setState(() => botMessageData["text"] = textChunk);
              } else if (status == "error") {
                setState(() {
                  botMessageData["text"] = textChunk;
                  botMessageData["isError"] = true;
                });
              } else {
                setState(() {
                  botMessageData["text"] = (botMessageData["text"] as String) + textChunk;
                });
              }
            } catch (e) {
              // Ignore incomplete JSON chunks internally
            }
            _scrollToBottom();
          }
        }
        
        // Finalize state
        setState(() {});

        // 保存最终机器人回复到 API
        await _saveMessageToApi({
          "sender": "bot",
          "text": botMessageData["text"],
          "timestamp": botMessageData["timestamp"],
          "isError": botMessageData["isError"] ?? false,
        });

      } else {
        final errorMessageData = {
          "sender": "bot",
          "text": "⚠️ Request failed, please try again later",
          "timestamp": DateTime.now(),
          "isError": true,
        };

        setState(() {
          _isLoading = false;
          _messages.add(errorMessageData);
        });
        _saveMessageToApi(errorMessageData);
      }
    } catch (e) {
      final errorMessageData = {
        "sender": "bot",
        "text": "⚠️ Network connection failed, please check your network and try again",
        "timestamp": DateTime.now(),
        "isError": true,
      };

      setState(() {
        _isLoading = false;
        _messages.add(errorMessageData);
      });
      _saveMessageToApi(errorMessageData);
    }

    setState(() {
      _isLoading = false;
    });
    _scrollToBottom();
  }

  void _showBackendAlertDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFED8936).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.info_outline, color: Color(0xFFED8936)),
            ),
            const SizedBox(width: 12),
            const Text(
              "Gentle Reminder",
              style: TextStyle(
                fontSize: 18, 
                fontWeight: FontWeight.w700,
                color: Color(0xFF2D3748),
              ),
            ),
          ],
        ),
        content: Text(
          message, 
          style: const TextStyle(fontSize: 16, color: Color(0xFF2D3748), height: 1.4),
        ),
        actions: [
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFED8936), Color(0xFFDD6B20)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "Got it",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showChatOptionsMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Chat Options',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3748),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Clear Chat History'),
              subtitle: const Text('Delete all messages in this chat'),
              onTap: () {
                Navigator.pop(context);
                _showClearChatDialog();
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showClearChatDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Clear Chat History'),
        content: const Text(
          'Are you sure you want to delete all messages? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteChatSession();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    return "${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      appBar: AppBar(
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667EEA).withOpacity(0.3),
                    spreadRadius: 2,
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.psychology, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "AI Buddy",
                    style: TextStyle(
                      fontSize: 20, 
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    "Your Mental Health Companion",
                    style: TextStyle(
                      fontSize: 12, 
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF9F7AEA), Color(0xFF667EEA)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: Colors.white,
            size: 22,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
          splashRadius: 24,
          padding: const EdgeInsets.all(8),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onPressed: _showChatOptionsMenu,
            splashRadius: 24,
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeController,
        child: Column(
          children: [
            // 聊天消息列表
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  final isUser = msg["sender"] == "user";
                  final isWelcome = msg["isWelcome"] ?? false;
                  final isError = msg["isError"] ?? false;
                  
                  return TweenAnimationBuilder<double>(
                    duration: Duration(milliseconds: 400 + (index * 100)),
                    tween: Tween(begin: 0.0, end: 1.0),
                    builder: (context, value, child) {
                      return Transform.translate(
                        offset: Offset(0, 30 * (1 - value)),
                        child: Opacity(
                          opacity: value,
                          child: _buildMessageBubble(msg, isUser, isWelcome, isError),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            
            // 加载指示器
            if (_isLoading)
              Container(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF667EEA).withOpacity(0.3),
                            spreadRadius: 1,
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.psychology, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 15,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                const Color(0xFF667EEA),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            "typing.....", 
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            
            // 输入区域
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 15,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FF),
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(
                            color: Colors.grey.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: TextField(
                          controller: _controller,
                          focusNode: _textFieldFocusNode,
                          maxLines: null,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFF2D3748),
                          ),
                          decoration: const InputDecoration(
                            hintText: "Share your thoughts...",
                            hintStyle: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.w400,
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: _isLoading ? null : _sendMessage,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: _isLoading
                              ? null
                              : const LinearGradient(
                                  colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                          color: _isLoading ? Colors.grey[300] : null,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: _isLoading ? null : [
                            BoxShadow(
                              color: const Color(0xFF667EEA).withOpacity(0.3),
                              spreadRadius: 1,
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.send_rounded,
                          color: _isLoading ? Colors.grey[600] : Colors.white,
                          size: 24,
                        ),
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

  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isUser, bool isWelcome, bool isError) {
    final timestamp = msg["timestamp"] as DateTime?;
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: isWelcome
                    ? const LinearGradient(colors: [Color(0xFF68D391), Color(0xFF38B2AC)])
                    : isError
                        ? const LinearGradient(colors: [Color(0xFFFC8181), Color(0xFFED8936)])
                        : const LinearGradient(colors: [Color(0xFF667EEA), Color(0xFF764BA2)]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: (isWelcome
                        ? const Color(0xFF68D391)
                        : isError
                            ? const Color(0xFFFC8181)
                            : const Color(0xFF667EEA)
                    ).withOpacity(0.3),
                    spreadRadius: 1,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                isWelcome ? Icons.waving_hand : 
                isError ? Icons.error_outline : Icons.favorite_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                gradient: isUser 
                    ? const LinearGradient(
                        colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: isUser 
                    ? null
                    : isError
                        ? const Color(0xFFFEF5E7)
                        : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isUser ? 20 : 6),
                  bottomRight: Radius.circular(isUser ? 6 : 20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: isUser 
                        ? const Color(0xFF667EEA).withOpacity(0.3)
                        : Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 15,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  isUser
                      ? Text(
                          msg["text"] ?? "",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                      : MarkdownBody(
                          data: msg["text"] ?? "",
                          styleSheet: MarkdownStyleSheet(
                            p: TextStyle(
                              fontSize: 16,
                              height: 1.4,
                              color: isError ? const Color(0xFFDD6B20) : const Color(0xFF2D3748),
                              fontWeight: FontWeight.w400,
                            ),
                            strong: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: isError ? const Color(0xFFDD6B20) : const Color(0xFF2D3748),
                            ),
                          ),
                        ),
                  if (timestamp != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _formatTime(timestamp),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: isUser 
                            ? Colors.white.withOpacity(0.7)
                            : Colors.grey[500],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 12),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF68D391), Color(0xFF38B2AC)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF68D391).withOpacity(0.3),
                    spreadRadius: 1,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.person,
                color: Colors.white,
                size: 20,
              ),
            ),
          ],
        ],
      ),
    );
  }
}