import 'dart:convert';
import 'package:http/http.dart' as http;

class ChatService {
  final List<Map<String, String>> _chatHistory = [];
  
  // Using Hugging Face's free inference API
  static const String _apiUrl = 'https://api-inference.huggingface.co/models/microsoft/DialoGPT-medium';
  
  Future<String> sendMessage(String message) async {
    try {
      // Add user message to history
      _chatHistory.add({'role': 'user', 'content': message});
      
      // Try AI response first
      final aiResponse = await _getAIResponse(message);
      if (aiResponse != null) {
        _chatHistory.add({'role': 'assistant', 'content': aiResponse});
        return aiResponse;
      }
      
      // Fallback to predefined responses
      return _getFallbackResponse(message);
    } catch (e) {
      print('Chat error: $e');
      return _getFallbackResponse(message);
    }
  }

  Future<String?> _getAIResponse(String message) async {
    try {
      // Add context about SewaMitr
      final contextualMessage = '''Context: You are helping with SewaMitr, a civic issue reporting app in India where citizens report issues like roads, water, electricity, garbage problems.

User question: $message

Provide a helpful, concise answer.''';

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'inputs': contextualMessage,
          'parameters': {
            'max_length': 150,
            'temperature': 0.7,
          }
        }),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List && data.isNotEmpty) {
          return data[0]['generated_text']?.toString().trim();
        }
      }
      return null;
    } catch (e) {
      print('AI API error: $e');
      return null;
    }
  }

  String _getFallbackResponse(String message) {
    final lowerMessage = message.toLowerCase();
    
    if (lowerMessage.contains('report') || lowerMessage.contains('रिपोर्ट')) {
      return 'To report an issue:\n1. Tap the "Report Issue" button\n2. Take photos of the problem\n3. Select the category (Road/Water/Electricity/Garbage)\n4. Add description and location\n5. Submit\n\nYour issue will be assigned to a worker who will fix it!';
    } else if (lowerMessage.contains('time') || lowerMessage.contains('समय') || lowerMessage.contains('long')) {
      return 'Resolution time varies by issue severity:\n• Minor issues: 2-3 days\n• Major issues: 5-7 days\n\nYou\'ll get notifications as workers make progress at 25%, 50%, 75%, and 100% completion!';
    } else if (lowerMessage.contains('track') || lowerMessage.contains('ट्रैक') || lowerMessage.contains('status')) {
      return 'You can track all your reports in the "My Reports" tab. You\'ll see:\n• Current status\n• Progress percentage\n• Worker updates\n• Photos of work done\n\nYou also get push notifications for every update!';
    } else if (lowerMessage.contains('language') || lowerMessage.contains('भाषा')) {
      return 'To change language:\n1. Go to Profile tab\n2. Tap "Change Language"\n3. Select English or Hindi (हिन्दी)\n\nThe entire app will switch to your chosen language!';
    } else if (lowerMessage.contains('vpn')) {
      return 'VPN must be disabled when reporting issues to ensure accurate location verification. This helps workers find the exact location of the problem.';
    } else if (lowerMessage.contains('notification') || lowerMessage.contains('alert')) {
      return 'You get notifications when:\n• Your issue is assigned to a worker\n• Worker makes progress (25%, 50%, 75%)\n• Issue is resolved (100%)\n\nCheck the bell icon 🔔 in the app to see all notifications!';
    } else if (lowerMessage.contains('worker') || lowerMessage.contains('assigned')) {
      return 'When you report an issue:\n1. Admin reviews it\n2. Assigns to appropriate worker\n3. Worker gets notified\n4. Worker visits location and fixes it\n5. You get updates at each step!';
    } else {
      return 'I\'m here to help! You can ask me about:\n\n• 📝 How to report issues\n• ⏱️ Resolution timelines\n• 📊 Tracking your reports\n• 🔔 Notifications\n• 🌐 Language settings\n• 👷 How workers fix issues\n• 🔒 VPN requirements\n\nJust ask your question!';
    }
  }

  void clearHistory() {
    _chatHistory.clear();
  }
}
