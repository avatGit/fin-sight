import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/services/sms_parser_service.dart';
import '../../core/providers/sms_provider.dart';
import '../../app/routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UnknownSmsScreen extends ConsumerWidget {
  const UnknownSmsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('SMS non reconnus', style: AppTypography.headingMedium),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          ValueListenableBuilder(
            valueListenable: Hive.box('unknown_sms').listenable(),
            builder: (context, box, _) {
              if (box.isEmpty) return const SizedBox.shrink();
              return TextButton.icon(
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      backgroundColor: AppColors.surface,
                      title: Text('Tout effacer', style: AppTypography.headingMedium),
                      content: Text(
                        'Effacer tous les ${box.length} SMS non reconnus ?',
                        style: AppTypography.bodyRegular,
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Annuler'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text('Effacer', style: TextStyle(color: AppColors.danger)),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) await Hive.box('unknown_sms').clear();
                },
                icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 18),
                label: Text('Tout effacer',
                    style: AppTypography.bodyRegular.copyWith(color: AppColors.danger, fontSize: 12)),
              );
            },
          ),
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box('unknown_sms').listenable(),
        builder: (context, box, _) {
          if (box.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline, size: 64, color: AppColors.success),
                  const SizedBox(height: AppSpacing.md),
                  Text('Aucun SMS non reconnu !', style: AppTypography.headingMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Tous les SMS ont été analysés correctement.',
                    style: AppTypography.bodyRegular.copyWith(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final keys = box.keys.toList();
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: keys.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, i) {
              final key = keys[i];
              final entry = box.get(key) as Map;
              return _UnknownSmsTile(
                key: ValueKey(key),
                smsKey: key,
                sender: entry['sender']?.toString() ?? 'Inconnu',
                body: entry['body']?.toString() ?? '',
                onRetry: (body, sender) async {
                  final tx = await SmsParserService.parseSms(body, sender);
                  if (tx != null) {
                    // Retirer de la liste des inconnus
                    await box.delete(key);
                    ref.read(pendingSmsProvider.notifier).state = [tx];
                    if (context.mounted) {
                      Navigator.pushNamed(context, Routes.smsConfirmation);
                    }
                  } else {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Ce format n\'est toujours pas reconnu.'),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                    }
                  }
                },
                onDelete: () async => await box.delete(key),
              );
            },
          );
        },
      ),
    );
  }
}

class _UnknownSmsTile extends StatefulWidget {
  final dynamic smsKey;
  final String sender;
  final String body;
  final Future<void> Function(String body, String sender) onRetry;
  final Future<void> Function() onDelete;

  const _UnknownSmsTile({
    super.key,
    required this.smsKey,
    required this.sender,
    required this.body,
    required this.onRetry,
    required this.onDelete,
  });

  @override
  State<_UnknownSmsTile> createState() => _UnknownSmsTileState();
}

class _UnknownSmsTileState extends State<_UnknownSmsTile> {
  bool _expanded = false;
  bool _isRetrying = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      widget.sender,
                      style: AppTypography.bodyRegular.copyWith(
                        color: AppColors.danger,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.body,
                      maxLines: _expanded ? null : 1,
                      overflow: _expanded ? null : TextOverflow.ellipsis,
                      style: AppTypography.bodyRegular.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          // Corps étendu
          if (_expanded) ...[
            Divider(color: AppColors.surfaceLight, height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // SMS complet
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      widget.body,
                      style: AppTypography.bodyRegular.copyWith(
                        fontSize: 12,
                        fontFamily: 'monospace',
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isRetrying
                              ? null
                              : () async {
                                  setState(() => _isRetrying = true);
                                  await widget.onRetry(widget.body, widget.sender);
                                  if (mounted) setState(() => _isRetrying = false);
                                },
                          icon: _isRetrying
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent))
                              : const Icon(Icons.refresh, size: 16, color: AppColors.accent),
                          label: Text(
                            _isRetrying ? 'Analyse...' : 'Réessayer',
                            style: AppTypography.bodyRegular.copyWith(
                              color: AppColors.accent,
                              fontSize: 12,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.accent),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      IconButton(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: widget.body));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Message copié dans le presse-papiers'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy, color: AppColors.accent, size: 20),
                        tooltip: 'Copier le message',
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      IconButton(
                        onPressed: widget.onDelete,
                        icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
                        tooltip: 'Supprimer',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
