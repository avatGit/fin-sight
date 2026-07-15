import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/services/ai_service.dart';
import '../../core/utils/connectivity.dart';
import '../../app/bottom_nav_bar.dart';
import '../../app/routes.dart';
import '../../core/providers/chat_provider.dart';

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;
  late final StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  bool _isOnline = true;

  @override
  void initState() {
    super.initState();
    _checkInitialConnectivity();
    _connectivitySubscription = ConnectivityService.onConnectivityChanged.listen((results) {
      final hasNet = results.contains(ConnectivityResult.mobile) ||
          results.contains(ConnectivityResult.wifi) ||
          results.contains(ConnectivityResult.ethernet);
      if (mounted) {
        setState(() {
          _isOnline = hasNet;
        });
      }
    });
  }

  Future<void> _checkInitialConnectivity() async {
    final hasNet = await ConnectivityService.hasInternet();
    if (mounted) {
      setState(() {
        _isOnline = hasNet;
      });
    }
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _controller.dispose();
    super.dispose();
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

  Future<void> _handleSend() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isLoading) return;

    final chatNotifier = ref.read(chatProvider.notifier);

    setState(() {
      _isLoading = true;
      _controller.clear();
    });

    // Add user message to state
    chatNotifier.sendMessage(text);
    _scrollToBottom();

    // Check connectivity
    final hasInternet = await ConnectivityService.hasInternet();
    if (!hasInternet) {
      chatNotifier.addAssistantMessage("Désolé, tu n'as pas de connexion internet. Je ne peux pas répondre pour le moment.");
      setState(() {
        _isLoading = false;
      });
      _scrollToBottom();
      return;
    }

    final response = await AiService.chat(text);

    chatNotifier.addAssistantMessage(response);
    setState(() {
      _isLoading = false;
    });
    _scrollToBottom();
  }

  void _showDeleteConfirmDialog(String sessionId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Supprimer la discussion', style: AppTypography.headingMedium),
        content: const Text(
          'Es-tu sûr de vouloir supprimer cette discussion ? Cette action est irréversible.',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              ref.read(chatProvider.notifier).deleteSession(sessionId);
              Navigator.pop(ctx);
            },
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    final activeSession = chatState.activeSession;
    final messages = activeSession?.messages ?? [];

    // Trigger scroll to bottom on load/update
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients && !_isLoading) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Assistant IA', style: AppTypography.headingMedium),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.history, color: AppColors.accent),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: AppColors.accent),
            onPressed: () {
              ref.read(chatProvider.notifier).startNewSession();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Nouvelle discussion commencée'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
      drawer: _buildHistoryDrawer(chatState),
      body: Column(
        children: [
          if (!_isOnline)
            Container(
              color: AppColors.danger.withValues(alpha: 0.1),
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off, color: AppColors.danger, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Mode hors-ligne : l\'assistant est désactivé',
                    style: TextStyle(color: AppColors.danger, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          Expanded(
            child: messages.isEmpty
                ? const Center(
                    child: Text(
                      'Aucun message dans cette discussion.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      return _buildMessageBubble(msg);
                    },
                  ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
              ),
            ),
          _buildInputArea(),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentRoute: Routes.assistant),
    );
  }

  Widget _buildHistoryDrawer(ChatState chatState) {
    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              alignment: Alignment.centerLeft,
              child: Text(
                'Historique',
                style: AppTypography.headingMedium.copyWith(color: AppColors.accent),
              ),
            ),
            const Divider(color: AppColors.surfaceLight, height: 1),
            ListTile(
              leading: const Icon(Icons.add, color: AppColors.accent),
              title: const Text(
                'Nouvelle discussion',
                style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
              ),
              onTap: () {
                ref.read(chatProvider.notifier).startNewSession();
                Navigator.pop(context); // Close drawer
              },
            ),
            const Divider(color: AppColors.surfaceLight, height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: chatState.sessions.length,
                itemBuilder: (context, index) {
                  final session = chatState.sessions[index];
                  final isActive = session.id == chatState.activeSessionId;
                  return ListTile(
                    leading: Icon(
                      Icons.chat_bubble_outline,
                      color: isActive ? AppColors.accent : AppColors.textSecondary,
                    ),
                    title: Text(
                      session.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isActive ? AppColors.accent : AppColors.textPrimary,
                        fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(
                      DateFormat('dd/MM/yyyy HH:mm').format(session.createdAt),
                      style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.textMuted),
                      onPressed: () => _showDeleteConfirmDialog(session.id),
                    ),
                    onTap: () {
                      ref.read(chatProvider.notifier).selectSession(session.id);
                      Navigator.pop(context); // Close drawer
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: msg.isUser ? AppColors.accent : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(msg.isUser ? 16 : 0),
            bottomRight: Radius.circular(msg.isUser ? 0 : 16),
          ),
        ),
        child: Text(
          msg.text,
          style: AppTypography.bodyRegular.copyWith(
            color: msg.isUser ? Colors.black : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.surfaceLight, width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              enabled: _isOnline,
              style: AppTypography.bodyRegular.copyWith(
                color: _isOnline ? AppColors.textPrimary : AppColors.textSecondary,
              ),
              decoration: InputDecoration(
                hintText: _isOnline ? 'Pose une question...' : 'Connexion internet requise...',
                hintStyle: const TextStyle(color: AppColors.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onSubmitted: (_) => _isOnline ? _handleSend() : null,
            ),
          ),
          IconButton(
            icon: Icon(Icons.send, color: _isOnline ? AppColors.accent : AppColors.textMuted),
            onPressed: _isOnline ? _handleSend : null,
          ),
        ],
      ),
    );
  }
}
