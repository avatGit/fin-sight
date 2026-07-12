import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:uuid/uuid.dart';
import '../../core/models/goal.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';

final goalsProvider = StreamProvider<List<Goal>>((ref) {
  final box = Hive.box<Goal>('goals');
  Stream<List<Goal>> watchGoals() async* {
    yield box.values.toList();
    await for (final _ in box.watch()) {
      yield box.values.toList();
    }
  }
  return watchGoals();
});

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncGoals = ref.watch(goalsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Objectifs d\'épargne', style: AppTypography.headingMedium),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: asyncGoals.when(
        data: (goals) {
          if (goals.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.track_changes, size: 64, color: AppColors.textMuted),
                  const SizedBox(height: AppSpacing.md),
                  Text('Aucun objectif défini', style: AppTypography.bodyRegular),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    text: 'Créer un objectif',
                    isFullWidth: false,
                    onPressed: () => _showAddGoalDialog(context),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              return _GoalItem(goal: goal).animate().fadeIn(delay: (index * 100).ms).slideX();
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Erreur: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddGoalDialog(context),
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  void _showAddGoalDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => const _AddGoalSheet(),
    );
  }
}

class _GoalItem extends StatelessWidget {
  final Goal goal;
  const _GoalItem({required this.goal});

  @override
  Widget build(BuildContext context) {
    final progress = (goal.savedAmount / goal.targetAmount).clamp(0.0, 1.0);
    final isCompleted = goal.savedAmount >= goal.targetAmount;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(goal.name, style: AppTypography.headingMedium),
              if (isCompleted)
                const Icon(Icons.check_circle, color: AppColors.success, size: 24),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progression: ${(progress * 100).toStringAsFixed(0)}%',
                style: AppTypography.bodyRegular.copyWith(fontSize: 12),
              ),
              Text(
                '${Formatters.formatCents(goal.savedAmount)} / ${Formatters.formatCents(goal.targetAmount)}',
                style: AppTypography.amountSmall.copyWith(fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceLight,
              color: isCompleted ? AppColors.success : AppColors.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                'Échéance: ${goal.deadline.day}/${goal.deadline.month}/${goal.deadline.year}',
                style: AppTypography.bodyRegular.copyWith(fontSize: 12),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _showAddSavingsDialog(context),
                child: const Text('Ajouter épargne', style: TextStyle(color: AppColors.accent)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddSavingsDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Ajouter de l\'épargne', style: AppTypography.headingMedium),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: AppTypography.amountSmall,
          decoration: const InputDecoration(labelText: 'Montant (FCFA)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              final amountFCFA = double.tryParse(controller.text) ?? 0;
              final amountCents = (amountFCFA * 100).round();
              goal.savedAmount += amountCents;
              if (goal.savedAmount >= goal.targetAmount) goal.isCompleted = true;
              goal.save();
              Navigator.pop(context);
            },
            child: const Text('Valider', style: TextStyle(color: AppColors.accent)),
          ),
        ],
      ),
    );
  }
}

class _AddGoalSheet extends StatefulWidget {
  const _AddGoalSheet();

  @override
  State<_AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends State<_AddGoalSheet> {
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  DateTime _deadline = DateTime.now().add(const Duration(days: 365));

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Nouvel Objectif', style: AppTypography.headingMedium),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Nom de l\'objectif (ex: Moto)'),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _targetController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Montant cible (FCFA)'),
          ),
          const SizedBox(height: AppSpacing.md),
          ListTile(
            title: const Text('Date d\'échéance'),
            subtitle: Text('${_deadline.day}/${_deadline.month}/${_deadline.year}'),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _deadline,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 3650)),
              );
              if (picked != null) setState(() => _deadline = picked);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            text: 'Créer l\'objectif',
            onPressed: () {
              final name = _nameController.text;
              final targetFCFA = double.tryParse(_targetController.text) ?? 0;
              final targetCents = (targetFCFA * 100).round();
              if (name.isNotEmpty && targetCents > 0) {
                final box = Hive.box<Goal>('goals');
                final goal = Goal(
                  id: const Uuid().v4(),
                  name: name,
                  targetAmount: targetCents,
                  savedAmount: 0,
                  deadline: _deadline,
                );
                box.add(goal);
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
    );
  }
}
