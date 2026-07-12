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

    // Calculate Net Balance
    int received = transactions
        .where((t) => t.type == 'income')
        .fold(0, (sum, t) => sum + t.amount);
    int sent = transactions
        .where((t) => t.type == 'expense')
        .fold(0, (sum, t) => sum + t.amount);
    int netBalance = (received - sent) - contact.settlementOffsetCents;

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
                  _buildNetBalanceCard(contact, netBalance),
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
                              Text('${t.date.day}/${t.date.month}/${t.date.year}', style: AppTypography.bodyRegular.copyWith(fontSize: 11)),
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
              _typeBadge(contact.contactType),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeBadge(String type) {
    String label = type == 'person' ? 'Personne' : type == 'merchant' ? 'Marchand' : 'Agent';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: const TextStyle(color: AppColors.accent, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildNetBalanceCard(Contact contact, int netBalance) {
    String text;
    Color color;
    if (netBalance > 0) {
      text = 'Il/Elle te doit ${Formatters.formatCents(netBalance)}';
      color = AppColors.success;
    } else if (netBalance < 0) {
      text = 'Tu lui dois ${Formatters.formatCents(netBalance.abs())}';
      color = AppColors.danger;
    } else {
      text = 'Vous êtes à l\'équilibre';
      color = AppColors.textSecondary;
    }

    return AppCard(
      color: color.withOpacity(0.1),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Text('SOLDE NET', style: AppTypography.bodyRegular.copyWith(fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          Text(text, style: AppTypography.headingMedium.copyWith(color: color)),
          const SizedBox(height: AppSpacing.md),
          if (netBalance != 0)
            TextButton(
              onPressed: () async {
                // Calculate raw balance again to update offset
                final transactions = Hive.box<Transaction>('transactions').values.where((t) => t.contactId == contact.id);
                int rawReceived = transactions.where((t) => t.type == 'income').fold(0, (sum, t) => sum + t.amount);
                int rawSent = transactions.where((t) => t.type == 'expense').fold(0, (sum, t) => sum + t.amount);
                contact.settlementOffsetCents = rawReceived - rawSent;
                await contact.save();
                setState(() {});
              },
              child: const Text('Marquer comme soldé', style: TextStyle(color: AppColors.accent, fontSize: 12)),
            ),
        ],
      ),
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
            decoration: const InputDecoration(
              hintText: 'Ajouter une note...',
              fillColor: AppColors.surface,
              filled: true,
              border: OutlineInputBorder(borderSide: BorderSide.none),
            ),
          )
        else
          Text(
            contact.note?.isNotEmpty == true ? contact.note! : 'Aucune note pour ce contact.',
            style: AppTypography.bodyRegular.copyWith(fontStyle: contact.note == null ? FontStyle.italic : null),
          ),
      ],
    );
  }
}
