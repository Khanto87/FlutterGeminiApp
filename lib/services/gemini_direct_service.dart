import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiDirectService {
  static const String _apiKey = 'AIzaSyBLZBXlWzpXogD_J07EDori8uOxwNHdDQQ';
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta';
  
  List<Map<String, dynamic>> _conversationHistory = [];
  
  static final GeminiDirectService _instance = GeminiDirectService._internal();
  
  factory GeminiDirectService() => _instance;
  
  GeminiDirectService._internal();
  
  Future<void> initialize() async {
    print('Initializing Direct Gemini service...');
    _conversationHistory = [];
    print('Direct Gemini service initialized');
  }
  
  Future<String> sendMessage(String message) async {
    try {
      print('Sending message via Direct Gemini API: ${message.substring(0, message.length > 50 ? 50 : message.length)}...');
      
      // Add user message to history
      _conversationHistory.add({
        'role': 'user',
        'parts': [{'text': message}]
      });
      
      // Try different models in order of preference
      List<String> models = [
        'gemini-1.5-flash-latest',
        'gemini-1.5-pro-latest', 
        'gemini-1.0-pro-latest'
      ];
      
      for (String model in models) {
        try {
          final response = await http.post(
            Uri.parse('$_baseUrl/models/$model:generateContent?key=$_apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [{'text': message}]
                }
              ],
              'generationConfig': {
                'temperature': 0.9,
                'topK': 1,
                'topP': 1,
                'maxOutputTokens': 2048,
              },
              'safetySettings': [
                {
                  'category': 'HARM_CATEGORY_HARASSMENT',
                  'threshold': 'BLOCK_NONE'
                },
                {
                  'category': 'HARM_CATEGORY_HATE_SPEECH',
                  'threshold': 'BLOCK_NONE'
                },
                {
                  'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
                  'threshold': 'BLOCK_NONE'
                },
                {
                  'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
                  'threshold': 'BLOCK_NONE'
                }
              ]
            }),
          );
          
          print('Response status code from $model: ${response.statusCode}');
          print('Full response body: ${response.body}');
          
          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            
            // Check for safety blocking first
            if (data['promptFeedback'] != null) {
              final feedback = data['promptFeedback'];
              print('Prompt feedback: $feedback');
              if (feedback['blockReason'] != null) {
                print('Message blocked by safety: ${feedback['blockReason']}');
                // For simple greetings, just return a friendly response
                if (message.toLowerCase().contains('hey') || 
                    message.toLowerCase().contains('hi') || 
                    message.toLowerCase().contains('hello')) {
                  return 'Hey there! How can I help you today?';
                }
                return 'Hi! How can I assist you today?';
              }
            }
            
            if (data['candidates'] != null && data['candidates'].isNotEmpty) {
              // Check if candidate was filtered
              final candidate = data['candidates'][0];
              if (candidate['finishReason'] == 'SAFETY') {
                print('Response filtered by safety');
                return 'Hello! How can I help you today?';
              }
              
              if (candidate['content'] != null && 
                  candidate['content']['parts'] != null &&
                  candidate['content']['parts'].isNotEmpty) {
                final aiResponse = candidate['content']['parts'][0]['text'];
                
                // Add AI response to history
                _conversationHistory.add({
                  'role': 'model',
                  'parts': [{'text': aiResponse}]
                });
                
                print('Successfully received response from $model');
                return aiResponse;
              }
            }
            
            print('Unexpected response structure: ${jsonEncode(data)}');
            throw Exception('No valid response in data');
          } else if (response.statusCode == 429) {
            print('Rate limit hit for model $model');
            continue; // Try next model
          } else {
            final errorData = jsonDecode(response.body);
            print('API error for model $model: ${errorData}');
            continue; // Try next model
          }
        } catch (modelError) {
          print('Failed with model $model: $modelError');
          if (model == models.last) {
            throw modelError; // Re-throw if last model
          }
          continue; // Try next model
        }
      }
      
      throw Exception('All models failed');
      
    } catch (e) {
      print('Error in Direct Gemini service: $e');
      
      final errorString = e.toString().toLowerCase();
      
      if (errorString.contains('quota') || errorString.contains('429')) {
        return 'API quota exceeded. Please try again in a few moments.';
      } else if (errorString.contains('network') || errorString.contains('connection')) {
        return 'Network error. Please check your internet connection.';
      } else if (errorString.contains('blocked') || errorString.contains('safety')) {
        return 'I understand you\'re trying to chat! How can I help you today?';
      } else {
        return 'I encountered an issue. Could you try rephrasing your message?';
      }
    }
  }
  
  Future<String> _sendSimplifiedMessage(String originalMessage, String model) async {
    try {
      print('Attempting simplified message approach...');
      
      // Send a neutral response that acknowledges the user
      final response = await http.post(
        Uri.parse('$_baseUrl/models/$model:generateContent?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [{'text': 'Respond friendly to: "$originalMessage"'}]
            }
          ],
          'generationConfig': {
            'temperature': 0.7,
            'maxOutputTokens': 150,
          },
          'safetySettings': [
            {
              'category': 'HARM_CATEGORY_HARASSMENT',
              'threshold': 'BLOCK_NONE'
            },
            {
              'category': 'HARM_CATEGORY_HATE_SPEECH',
              'threshold': 'BLOCK_NONE'
            },
            {
              'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
              'threshold': 'BLOCK_NONE'
            },
            {
              'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
              'threshold': 'BLOCK_NONE'
            }
          ]
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['candidates'] != null && data['candidates'].isNotEmpty) {
          return data['candidates'][0]['content']['parts'][0]['text'];
        }
      }
      
      // Fallback response
      return 'Hello! I\'m here to help. What would you like to talk about?';
      
    } catch (e) {
      return 'Hi there! How can I assist you today?';
    }
  }
  
  void clearHistory() {
    _conversationHistory = [];
  }
}