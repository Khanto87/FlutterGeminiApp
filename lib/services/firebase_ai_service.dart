import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_ai/firebase_ai.dart';

class FirebaseAIService {
  GenerativeModel? _model;
  ChatSession? _chat;

  static final FirebaseAIService _instance = FirebaseAIService._internal();

  factory FirebaseAIService() => _instance;

  FirebaseAIService._internal();

  Future<void> initialize() async {
    try {
      print('Initializing Firebase AI service...');
      
      if (Firebase.apps.isEmpty) {
        throw Exception(
            'Firebase not initialized, Please Initialize Firebase Again!');
      }

      print('Firebase apps found: ${Firebase.apps.length}');
      print('Current platform: ${Firebase.app().options.toString()}');

      // Try different model names in case gemini-2.0-flash-exp is not available
      List<String> modelNames = [
        'gemini-2.0-flash-exp',
        'gemini-1.5-flash',
        'gemini-1.5-pro',
        'gemini-pro'
      ];

      Exception? lastException;
      
      for (String modelName in modelNames) {
        try {
          print('Attempting to initialize with model: $modelName');
          
          _model = FirebaseAI.googleAI().generativeModel(
              model: modelName,
              generationConfig: GenerationConfig(
                temperature: 0.7,
                topK: 40,
                topP: 0.95,
                maxOutputTokens: 1000,
              ),
              safetySettings: [
                SafetySetting(
                  HarmCategory.harassment,
                  HarmBlockThreshold.none,
                  null,
                ),
                SafetySetting(
                  HarmCategory.hateSpeech,
                  HarmBlockThreshold.none,
                  null,
                ),
                SafetySetting(
                  HarmCategory.sexuallyExplicit,
                  HarmBlockThreshold.none,
                  null,
                ),
                SafetySetting(
                  HarmCategory.dangerousContent,
                  HarmBlockThreshold.none,
                  null,
                ),
              ]
          );

          _chat = _model!.startChat(history: []);
          
          print('Firebase AI initialized successfully with model: $modelName');
          return; // Success, exit the loop
          
        } catch (e) {
          print('Failed to initialize with model $modelName: $e');
          lastException = Exception('Model $modelName failed: $e');
          _model = null;
          _chat = null;
          continue; // Try next model
        }
      }
      
      // If we get here, all models failed
      throw lastException ?? Exception('All model initialization attempts failed');
      
    } catch (e) {
      print('Firebase AI initialization failed completely: $e');
      print('Error type: ${e.runtimeType}');
      print('Stack trace: ${StackTrace.current}');
      throw Exception("Firebase AI initialization failed: $e");
    }
  }

  Future<String> sendMessage(String message) async {
    try {
      print('Sending message: ${message.substring(0, message.length > 50 ? 50 : message.length)}...');
      
      if (_chat == null || _model == null) {
        throw Exception(
            'Firebase AI not initialized, Please Initialize Firebase Again!');
      }

      final content = Content.text(message);
      print('Created content object for message');

      final response = await _chat!.sendMessage(content);
      print('Received response from Firebase AI');

      final text = response.text;
      if (text == null || text.isEmpty) {
        print('Response text is null or empty');
        throw Exception('Empty response from Firebase AI');
      }

      print('Successfully processed AI response: ${text.substring(0, text.length > 100 ? 100 : text.length)}...');
      return text;
    } catch (e) {
      print("Detailed Error Sending Message: $e");
      print("Error type: ${e.runtimeType}");
      print("Stack trace: ${StackTrace.current}");

      // More specific error handling
      final errorString = e.toString().toLowerCase();
      
      if (errorString.contains('quota') || errorString.contains('limit')) {
        return 'API quota exceeded. Please try again later.';
      } else if (errorString.contains('network') || errorString.contains('connection')) {
        return 'Network error. Please check your connection.';
      } else if (errorString.contains('not initialized') || errorString.contains('null')) {
        return 'AI service is not ready. Please restart the app.';
      } else if (errorString.contains('api key') || errorString.contains('authentication')) {
        return 'Authentication error. Please check API key configuration.';
      } else if (errorString.contains('model') || errorString.contains('unavailable')) {
        return 'AI model is currently unavailable. Please try again later.';
      } else if (errorString.contains('safety') || errorString.contains('blocked')) {
        return 'Message was blocked by safety filters. Please rephrase your message.';
      } else {
        return 'Sorry, I encountered an error: ${e.toString()}. Please try again.';
      }
    }
  }

  void clearHistory() {
    if (_model != null) {
      _chat = _model!.startChat(history: []);
    }
  }

  bool get isInitialized => _model != null && _chat != null;
}