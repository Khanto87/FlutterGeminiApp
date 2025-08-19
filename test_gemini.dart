import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

void main() async {
  const apiKey = 'AIzaSyBLZBXlWzpXogD_J07EDori8uOxwNHdDQQ';
  
  print('Testing Gemini API directly...\n');
  
  // Test different models
  final models = [
    'gemini-1.5-flash-latest',
    'gemini-1.5-pro-latest', 
    'gemini-pro',
    'gemini-1.0-pro'
  ];
  
  for (final model in models) {
    print('Testing model: $model');
    
    try {
      final response = await http.post(
        Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [{
            'parts': [{
              'text': 'Say hello'
            }]
          }],
          'safetySettings': [
            {'category': 'HARM_CATEGORY_HARASSMENT', 'threshold': 'BLOCK_NONE'},
            {'category': 'HARM_CATEGORY_HATE_SPEECH', 'threshold': 'BLOCK_NONE'},
            {'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT', 'threshold': 'BLOCK_NONE'},
            {'category': 'HARM_CATEGORY_DANGEROUS_CONTENT', 'threshold': 'BLOCK_NONE'}
          ]
        }),
      );
      
      print('Status: ${response.statusCode}');
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        if (data['candidates'] != null && data['candidates'].isNotEmpty) {
          print('✓ SUCCESS: ${data['candidates'][0]['content']['parts'][0]['text']}\n');
        } else if (data['promptFeedback'] != null) {
          print('✗ BLOCKED: ${data['promptFeedback']}\n');
        } else {
          print('✗ EMPTY RESPONSE\n');
        }
      } else {
        print('✗ ERROR: ${data['error']?['message'] ?? data}\n');
      }
    } catch (e) {
      print('✗ EXCEPTION: $e\n');
    }
  }
  
  exit(0);
}