import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({required this.text, required this.isUser, required this.timestamp});

  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'isUser': isUser,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ChatMessage.fromMap(Map<dynamic, dynamic> map) {
    return ChatMessage(
      text: map['text'] as String,
      isUser: map['isUser'] as bool,
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }
}

class ChatSession {
  final String id;
  final String title;
  final DateTime createdAt;
  final List<ChatMessage> messages;

  ChatSession({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.messages,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt.toIso8601String(),
      'messages': messages.map((m) => m.toMap()).toList(),
    };
  }

  factory ChatSession.fromMap(Map<dynamic, dynamic> map) {
    return ChatSession(
      id: map['id'] as String,
      title: map['title'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      messages: (map['messages'] as List)
          .map((m) => ChatMessage.fromMap(m as Map))
          .toList(),
    );
  }

  ChatSession copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    List<ChatMessage>? messages,
  }) {
    return ChatSession(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      messages: messages ?? this.messages,
    );
  }
}

class ChatState {
  final List<ChatSession> sessions;
  final String? activeSessionId;

  ChatState({required this.sessions, this.activeSessionId});

  ChatSession? get activeSession {
    if (activeSessionId == null) return null;
    final index = sessions.indexWhere((s) => s.id == activeSessionId);
    return index != -1 ? sessions[index] : null;
  }

  ChatState copyWith({List<ChatSession>? sessions, String? activeSessionId}) {
    return ChatState(
      sessions: sessions ?? this.sessions,
      activeSessionId: activeSessionId ?? this.activeSessionId,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  ChatNotifier() : super(ChatState(sessions: [])) {
    _loadFromHive();
  }

  final _box = Hive.box('chats');

  void _loadFromHive() {
    final List<dynamic>? rawSessions = _box.get('sessions') as List<dynamic>?;
    if (rawSessions != null && rawSessions.isNotEmpty) {
      final sessions = rawSessions
          .map((s) => ChatSession.fromMap(s as Map))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final String? activeId = _box.get('activeSessionId') as String?;
      final activeSessionId = (activeId != null && sessions.any((s) => s.id == activeId))
          ? activeId
          : sessions.first.id;

      state = ChatState(sessions: sessions, activeSessionId: activeSessionId);
    } else {
      startNewSession(isDefault: true);
    }
  }

  void _saveToHive() {
    _box.put('sessions', state.sessions.map((s) => s.toMap()).toList());
    _box.put('activeSessionId', state.activeSessionId);
  }

  void startNewSession({bool isDefault = false}) {
    final newSession = ChatSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: 'Nouvelle discussion',
      createdAt: DateTime.now(),
      messages: [
        ChatMessage(
          text: "Bonjour ! Je suis ton assistant FinSight. Comment puis-je t'aider aujourd'hui ?",
          isUser: false,
          timestamp: DateTime.now(),
        ),
      ],
    );

    final updatedSessions = [newSession, ...state.sessions];
    state = state.copyWith(
      sessions: updatedSessions,
      activeSessionId: newSession.id,
    );
    _saveToHive();
  }

  void selectSession(String id) {
    if (state.sessions.any((s) => s.id == id)) {
      state = state.copyWith(activeSessionId: id);
      _saveToHive();
    }
  }

  void deleteSession(String id) {
    final updatedSessions = state.sessions.where((s) => s.id != id).toList();
    String? newActiveId = state.activeSessionId;

    if (newActiveId == id) {
      newActiveId = updatedSessions.isNotEmpty ? updatedSessions.first.id : null;
    }

    state = ChatState(sessions: updatedSessions, activeSessionId: newActiveId);
    if (updatedSessions.isEmpty) {
      startNewSession();
    } else {
      _saveToHive();
    }
  }

  void sendMessage(String text) {
    final activeId = state.activeSessionId;
    if (activeId == null) return;

    final sessionIndex = state.sessions.indexWhere((s) => s.id == activeId);
    if (sessionIndex == -1) return;

    final session = state.sessions[sessionIndex];

    // Create user message
    final userMsg = ChatMessage(text: text, isUser: true, timestamp: DateTime.now());

    // Update title if it was the default title
    String newTitle = session.title;
    if (session.messages.length == 1 || session.title == 'Nouvelle discussion') {
      newTitle = text.length > 30 ? '${text.substring(0, 27)}...' : text;
    }

    final updatedMessages = [...session.messages, userMsg];
    final updatedSession = session.copyWith(
      messages: updatedMessages,
      title: newTitle,
    );

    final updatedSessions = List<ChatSession>.from(state.sessions);
    updatedSessions[sessionIndex] = updatedSession;
    state = state.copyWith(sessions: updatedSessions);
    _saveToHive();
  }

  void addAssistantMessage(String text) {
    final activeId = state.activeSessionId;
    if (activeId == null) return;

    final sessionIndex = state.sessions.indexWhere((s) => s.id == activeId);
    if (sessionIndex == -1) return;

    final session = state.sessions[sessionIndex];
    final assistantMsg = ChatMessage(text: text, isUser: false, timestamp: DateTime.now());

    final updatedMessages = [...session.messages, assistantMsg];
    final updatedSession = session.copyWith(messages: updatedMessages);

    final updatedSessions = List<ChatSession>.from(state.sessions);
    updatedSessions[sessionIndex] = updatedSession;
    state = state.copyWith(sessions: updatedSessions);
    _saveToHive();
  }
}

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  return ChatNotifier();
});
