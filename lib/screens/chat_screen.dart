import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../models/message.dart';
import '../services/firebase_ai_service.dart';
import '../services/gemini_direct_service.dart';
import '../widgets/message_bubble.dart';
import '../widgets/typing_indicator.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final List<Message> _messages = [];
  final ScrollController _scrollController = ScrollController();
  final FirebaseAIService _firebaseAIService = FirebaseAIService();
  final GeminiDirectService _geminiDirectService = GeminiDirectService();
  static const String _apiKey = 'AIzaSyBLZBXlWzpXogD_J07EDori8uOxwNHdDQQ';
  
  bool _useFirebaseAI = true;

  bool _isTyping = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeService();
  }

  Future<void> _initializeService() async {
    try {
      // Use direct Gemini API (Firebase Vertex AI requires billing)
      print('Initializing Direct Gemini API service...');
      await _geminiDirectService.initialize();
      _useFirebaseAI = false;
      print('Direct Gemini service initialized successfully');
      
      setState(() {
        _isInitialized = true;
      });

      // Add Welcome Message with service info
      final serviceType = _useFirebaseAI ? 'Firebase AI' : 'Direct Gemini API';
      _addMessage(
        Message(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          content:
              "Hello! I'm your AI assistant powered by $serviceType and I'd like to be helpful!",
          sender: MessageSender.ai,
          timestamp: DateTime.now(),
        ),
      );
    } catch (e) {
      setState(() {
        _isInitialized = false;
      });
      _addMessage(
        Message(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          content: "Failed to Initialize AI Services with Error: $e",
          sender: MessageSender.ai,
          timestamp: DateTime.now(),
          isError: true,
        ),
      );
    }
  }

  void _addMessage(Message message) {
    setState(() {
      _messages.add(message);
    });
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

  Future<void> _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty || !_isInitialized) return;

    //   clear input field after send
    _textController.clear();

    //   add user message
    final userMessage = Message(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: text,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
    );
    _addMessage(userMessage);

    setState(() {
      _isTyping = true;
    });

    try {
      // Use appropriate AI service based on initialization
      String aiResponse;
      if (_useFirebaseAI) {
        print('Using Firebase AI service for message');
        aiResponse = await _firebaseAIService.sendMessage(text);
      } else {
        print('Using Direct Gemini service for message');
        aiResponse = await _geminiDirectService.sendMessage(text);
      }
      
      final aiMessage = Message(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: aiResponse,
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
      );
      _addMessage(aiMessage);
    } catch (e) {
      // Error handling stays the same
      final errorMessage = Message(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: "Error: $e",
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
        isError: true,
      );
      _addMessage(errorMessage);
    } finally {
      if (mounted) {
        setState(() {
          _isTyping = false;
        });
      }
    }
  }

  void _clearChat() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Clear Chat'),
          content: const Text("Are you sure you want to clear the chat!?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel!'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _messages.clear();
                });
                if (_useFirebaseAI) {
                  _firebaseAIService.clearHistory();
                }
                Navigator.pop(context);
                _addMessage(
                  Message(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    content: "Chat cleared!",
                    sender: MessageSender.ai,
                    timestamp: DateTime.now(),
                  ),
                );
              },
              child: const Text('Clear Now!'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firebase AI Chat Assistant'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _messages.isNotEmpty ? _clearChat : null,
            tooltip: 'Clear Chat',
          ),
        ],
      ),
      body: Column(
        children: [
          //Connection Status
          if (!_isInitialized)
            Container(
              color: Colors.orange[100],
              padding: const EdgeInsets.all(16),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.warning, size: 16, color: Colors.orange),
                  SizedBox(width: 8),
                  Text(
                    'Ai Service Initializing',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 18,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.5),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(8),
                    itemCount: _messages.length + (_isTyping ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index < _messages.length) {
                        return MessageBubble(message: _messages[index]);
                      } else {
                        return const TypingIndicator();
                      }
                    },
                  ),
          ),

          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),

            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      maxLength: null,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: _isInitialized
                            ? 'Message your Agent'
                            : 'Waiting for Agent to connect!',
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      enabled: _isInitialized && !_isTyping,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),

                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: IconButton(
                      onPressed: (_isInitialized && !_isTyping && _textController.text.trim().isNotEmpty) ? _sendMessage : null,
                      icon: Icon(_isTyping ? Icons.stop : Icons.send),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
