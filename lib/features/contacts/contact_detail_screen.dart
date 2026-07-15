import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/models/contact.dart';
import '../../core/models/transaction.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';
import '../../app/routes.dart';

// TODO: Module Dettes & Prêts à implémenter en V2
// Permettra à l'utilisateur de créer manuellement des
// dettes/prêts associés à un contact, indépendamment
// de l'historique des transactions Mobile Money.

class ContactDetailScreen extends ConsumerStatefulWidget {
  final String contactId;
  const ContactDetailScreen({super.key, required this.contactId});

  @override
  ConsumerState<ContactDetailScreen> createState() => _ContactDetailScreenState();
}

class _ContactDetailScreenState extends ConsumerState<ContactDetailScreen> {
  late TextEditingController _noteController;
  bool _isEditingNote = false;

  @override
  void initState() {
    super.initState();
    final contact = Hive.box<Contact>('contacts').get(widget.contactId);
    _noteController = TextEditingController(text: contact?.note);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final contact = Hive.box<Contact>('contacts').get(widget.contactId);
    if (contact == null) return const Scaffold(body: Center(child: Text('Contact introuvable')));

    final transactions = Hive.box<Transaction>('transactions')
        .values
        .where((t) => t.contactId == contact.id)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // Summary of exchanges
    int totalReceived = transactions
        .where((t) => t.type == 'income')
        .fold(0, (sum, t) => sum + t.amount);
    int totalSent = transactions
        .where((t) => t.type == 'expense')
        .fold(0, (sum, t) => sum + t.amount);

    // TÂCHE A1 — Calcul du solde net
    int netBalance = totalReceived - totalSent;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(contact),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildNetBalanceCard(netBalance),
                  const SizedBox(height: AppSpacing.md),
                  _buildExchangeSummary(totalReceived, totalSent),
                  const SizedBox(height: AppSpacing.lg),
                  _buildNoteSection(contact),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Historique', style: AppTypography.headingMedium),
                      Text('${transactions.length} transactions', style: AppTypography.bodyRegular.copyWith(fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final t = transactions[index];
                final isIncome = t.type == 'income';
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                  child: AppCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Icon(
                          isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                          color: isIncome ? AppColors.success : AppColors.danger,
                          size: 16,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.description.isNotEmpty ? t.description : (isIncome ? 'Reçu' : 'Envoyé'),
                                style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                              ),
                              Row(
                                children: [
                                  _operatorBadge(t.operator),
                                  const SizedBox(width: 8),
                                  Text('${t.date.day}/${t.date.month}/${t.date.year}', style: AppTypography.bodyRegular.copyWith(fontSize: 11)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Text(
                          Formatters.formatCents(t.amount),
                          style: AppTypography.amountSmall.copyWith(
                            color: isIncome ? AppColors.success : AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
              childCount: transactions.length,
            ),
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
        ],
      ),
      floatingActionButton: AppButton(
        text: 'Nouvelle transaction',
        isFullWidth: false,
        onPressed: () => Navigator.pushNamed(
          context,
          Routes.addTransaction,
          arguments: {'contactId': contact.id, 'name': contact.name},
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildSliverAppBar(Contact contact) {
    return SliverAppBar(
      expandedHeight: 200.0,
      backgroundColor: AppColors.surface,
      floating: false,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(contact.name, style: AppTypography.headingMedium.copyWith(color: AppColors.textPrimary)),
        background: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.surfaceLight,
                child: Text(
                  contact.name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontSize: 32, color: AppColors.accent, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _typeBadge(contact.contactType),
                  const SizedBox(width: 8),
                  _buildOperatorBadges(contact.operator),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOperatorBadges(String op) {
    if (op == 'both') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _circleBadge(AppColors.orangeMoney),
          const SizedBox(width: 4),
          _circleBadge(AppColors.moovMoney),
        ],
      );
    }
    return _circleBadge(
      op == 'orange' ? AppColors.orangeMoney : op == 'moov' ? AppColors.moovMoney : Colors.grey,
    );
  }

  Widget _circleBadge(Color color) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _typeBadge(String type) {
    String label = type == 'person' ? 'Personne' : type == 'merchant' ? 'Marchand' : 'Agent';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: const TextStyle(color: AppColors.accent, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _operatorBadge(String op) {
    Color color;
    String label;
    if (op == 'orange') {
      color = AppColors.orangeMoney;
      label = 'Orange';
    } else if (op == 'moov') {
      color = AppColors.moovMoney;
      label = 'Moov';
    } else {
      color = AppColors.surfaceLight;
      label = 'Manuel';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildNetBalanceCard(int net) {
    final bool isUserOwed = net < 0; // J'ai envoyé plus que j'ai reçu
    final bool isUserOwing = net > 0; // J'ai reçu plus que j'ai envoyé

    Color color = AppColors.textSecondary;
    String label = "Échanges équilibrés";
    if (isUserOwed) {
      color = AppColors.accent;
      label = "Te doit";
    } else if (isUserOwing) {
      color = AppColors.warning;
      label = "Tu lui dois";
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(), style: AppTypography.bodyRegular.copyWith(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
              const SizedBox(height: 4),
              Text(Formatters.formatCents(net.abs()), style: AppTypography.amountLarge.copyWith(fontSize: 24, color: color)),
            ],
          ),
          if (net != 0)
            AppButton(
              text: 'Solder',
              isFullWidth: false,
              backgroundColor: color.withValues(alpha: 0.1),
              textColor: color,
              onPressed: () {
                // Future: Create a manual transaction to settle
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Créez une transaction manuelle pour solder ce montant.')),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildExchangeSummary(int received, int sent) {
    return Row(
      children: [
        Expanded(
          child: AppCard(
            color: AppColors.success.withValues(alpha: 0.05),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total reçu', style: AppTypography.bodyRegular.copyWith(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                FittedBox(
                  child: Text(Formatters.formatCents(received), style: AppTypography.amountSmall.copyWith(color: AppColors.success)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: AppCard(
            color: AppColors.danger.withValues(alpha: 0.05),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total envoyé', style: AppTypography.bodyRegular.copyWith(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                FittedBox(
                  child: Text(Formatters.formatCents(sent), style: AppTypography.amountSmall.copyWith(color: AppColors.danger)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoteSection(Contact contact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Note personnelle', style: AppTypography.headingMedium.copyWith(fontSize: 16)),
            IconButton(
              icon: Icon(_isEditingNote ? Icons.check : Icons.edit, size: 18, color: AppColors.accent),
              onPressed: () async {
                if (_isEditingNote) {
                  contact.note = _noteController.text;
                  await contact.save();
                }
                setState(() => _isEditingNote = !_isEditingNote);
              },
            ),
          ],
        ),
        if (_isEditingNote)
          TextField(
            controller: _noteController,
            style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary),
            maxLines: 3,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Ajouter une note...',
              fillColor: AppColors.surface,
              filled: true,
              border: OutlineInputBorder(borderSide: BorderSide.none),
            ),
          )
        else
          Text(
            contact.note?.isNotEmpty == true ? contact.note! : 'Ajouter une note...',
            style: AppTypography.bodyRegular.copyWith(
              fontStyle: contact.note?.isNotEmpty == true ? null : FontStyle.italic,
              color: contact.note?.isNotEmpty == true ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
      ],
    );
  }
}
