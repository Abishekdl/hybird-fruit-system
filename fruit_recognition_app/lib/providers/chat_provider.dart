import 'package:flutter/material.dart';
import '../models/chat_message.dart';
import '../services/api_service.dart';

class ChatProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;

  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;

  ChatProvider() {
    // Add welcome message
    _messages.add(ChatMessage(
      message: '👋 Hi! I\'m your fruit recognition assistant. Upload an image to get started, or ask me about fruits, nutrition, storage, and varieties!',
      isUser: false,
    ));
  }

  Future<void> sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    // Add user message
    _messages.add(ChatMessage(message: message, isUser: true));
    notifyListeners();

    // Set loading
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.sendChatMessage(message);
      _messages.add(ChatMessage(
        message: response['response'] ?? 'No response',
        isUser: false,
      ));
    } catch (e) {
      _messages.add(ChatMessage(
        message: 'Sorry, I encountered an error. Please try again.',
        isUser: false,
      ));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearMessages() {
    _messages.clear();
    _messages.add(ChatMessage(
      message: '👋 Hi! I\'m your fruit recognition assistant. Upload an image to get started, or ask me about fruits, nutrition, storage, and varieties!',
      isUser: false,
    ));
    notifyListeners();
  }
}
