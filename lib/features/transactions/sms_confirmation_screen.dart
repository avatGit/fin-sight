import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/transaction.dart';
import '../../core/models/category.dart';
import '../../core/models/wallet_balance.dart';
import '../../core/providers/sms_provider.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/services/contact_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/utils/finance_utils.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';
import 'package:hive/hive.dart';

class SmsConfirmationScreen extends ConsumerWidget {
  const SmsConfirmationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingSmsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Confirmer les transactions SMS'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: pending.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline, size: 64, color: AppColors.primaryLight),
                  const SizedBox(height: AppSpacing.md),
                  Text('Tout est à jour !', style: AppTypography.headingMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text('Aucun nouveau SMS à confirmer.', style: AppTypography.bodyRegular),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: pending.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
              itemBuilder: (context, index) {
                return _SmsConfirmationCard(
                  key: ValueKey(pending[index].transactionId ?? index.toString()),
                  transaction: pending[index],
                  index: index,
                );
              },
            ),
    );
  }
}

class _SmsConfirmationCard extends ConsumerStatefulWidget {
  final Transaction transaction;
  final int index;
  const _SmsConfirmationCard({super.key, required this.transaction, required this.index});

  @override
  ConsumerState<_SmsConfirmationCard> createState() => _SmsConfirmationCardState();
}

class _SmsConfirmationCardState extends ConsumerState<_SmsConfirmationCard> {
  late String _categoryId;
  late TextEditingController _descriptionController;
  bool _isRawSmsExpanded = false;

  @override
  void initState() {
    super.initState();
    
    // BUG 1 Correction: Validate categoryId exists in Hive, otherwise fallback to 'general'
    final box = Hive.box<Category>('categories');
    final String suggestedId = widget.transaction.categoryId;
    if (box.containsKey(suggestedId)) {
      _categoryId = suggestedId;
    } else {
      _categoryId = 'general';
    }
    
    _descriptionController = TextEditingController(text: widget.transaction.description);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final tx = widget.transaction;
    tx.categoryId = _categoryId;
    tx.description = _descriptionController.text;
    
    // TÂCHE A2 — Alimentation automatique des contacts
    // Ne pas créer de contact pour internal_transfer, telecom, SONABEL, etc.
    final bool shouldCreateContact = tx.type != 'internal_transfer' && 
                                     tx.categoryId != 'telecom' && 
                                     tx.categoryId != 'electricity' && 
                                     tx.categoryId != 'water';

    if (shouldCreateContact && tx.smsSenderName != null) {
      final contact = await ContactService.findOrCreateContact(
        name: tx.smsSenderName!,
        rawNumber: tx.smsSenderPhone ?? '',
        smsContactType: tx.smsContactType ?? 'person',
        operator: tx.operator,
      );
      tx.contactId = contact.id;
    }

    // TÂCHE A3 — Mise à jour WalletBalance
    if (tx.balanceAfter != null) {
      final balanceBox = Hive.box<WalletBalance>('balances');
      final balance = balanceBox.get(tx.operator) ?? 
          WalletBalance(operator: tx.operator, normalBalance: 0, lastUpdated: DateTime.now());
      
      balance.normalBalance = tx.balanceAfter!;
      if (tx.coffreBalance != null) {
        balance.coffreBalance = tx.coffreBalance;
      }
      balance.lastUpdated = DateTime.now();
      await balance.save();

      // Trigger balance alert
      NotificationService.checkBalanceAlert(tx.operator, tx.balanceAfter!);
    }

    // Save Transaction to Hive
    final txBox = Hive.box<Transaction>('transactions');
    await txBox.add(tx);

    // Détection d'anomalie immédiate
    try {
      final allTxs = txBox.values.toList();
      final anomalies = FinanceUtils.detectAnomalies(allTxs);
      final hasAnomaly = anomalies.any((a) => a.transaction.transactionId == tx.transactionId);
      if (hasAnomaly) {
        final anomaly = anomalies.firstWhere((a) => a.transaction.transactionId == tx.transactionId);
        await NotificationService.sendNotification(
          title: 'Dépense inhabituelle ! ⚠️',
          body: 'Ta dépense de ${Formatters.formatCents(tx.amount)} pour "${tx.description}" dépasse de ${anomaly.ratio.toStringAsFixed(1)}x la moyenne de cette catégorie.',
        );
      }
    } catch (_) {}

    // Mark as processed in settings
    final settings = Hive.box('settings');
    final processed = List<String>.from(settings.get('processed_sms_ids', defaultValue: <String>[]) as List);
    if (tx.transactionId != null) {
      processed.add(tx.transactionId!);
      await settings.put('processed_sms_ids', processed);
    }

    // BUG 2 Correction: Explicitly invalidate transactionsProvider to refresh Dashboard
    ref.invalidate(transactionsProvider);

    // Remove from pending list
    final currentPending = [...ref.read(pendingSmsProvider)];
    currentPending.removeAt(widget.index);
    ref.read(pendingSmsProvider.notifier).state = currentPending;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction enregistrée avec succès')),
      );
    }
  }

  void _ignore() {
    final currentPending = [...ref.read(pendingSmsProvider)];
    currentPending.removeAt(widget.index);
    ref.read(pendingSmsProvider.notifier).state = currentPending;
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;
    final isIncome = tx.type == 'income';
    final categories = Hive.box<Category>('categories').values.toList();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildOperatorBadge(tx.operator),
              Text(
                tx.date.day == DateTime.now().day ? 'Aujourd\'hui' : '${tx.date.day}/${tx.date.month}',
                style: AppTypography.bodyRegular.copyWith(fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Text(
              Formatters.formatCents(tx.amount),
              style: AppTypography.amountLarge.copyWith(
                fontSize: 32,
                color: isIncome ? AppColors.success : AppColors.danger,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildFieldLabel('Description'),
          TextField(
            controller: _descriptionController,
            style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 8),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.surfaceLight)),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.accent)),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildFieldLabel('Catégorie'),
          _buildCategoryDropdown(categories),
          const SizedBox(height: AppSpacing.lg),
          _buildRawSmsSection(tx.rawSms),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: _ignore,
                  child: Text('Ignorer', style: TextStyle(color: AppColors.danger.withValues(alpha: 0.8))),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppButton(
                  text: 'Enregistrer',
                  onPressed: _confirm,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDropdown(List<Category> categories) {
    // BUG 1: Ensure unique IDs and that _categoryId is in the list
    final Map<String, Category> uniqueCategories = {for (var c in categories) c.id: c};
    final List<Category> dropdownItems = uniqueCategories.values.toList();
    
    // Safety check again in build just in case
    String effectiveValue = _categoryId;
    if (!uniqueCategories.containsKey(effectiveValue)) {
      effectiveValue = 'general';
    }

    return DropdownButton<String>(
      value: effectiveValue,
      isExpanded: true,
      dropdownColor: AppColors.surface,
      underline: Container(height: 1, color: AppColors.surfaceLight),
      items: dropdownItems.map((c) => DropdownMenuItem(
        value: c.id,
        child: Row(
          children: [
            Text(c.icon),
            const SizedBox(width: AppSpacing.sm),
            Text(c.name, style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary)),
          ],
        ),
      )).toList(),
      onChanged: (v) => setState(() => _categoryId = v!),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label.toUpperCase(),
      style: AppTypography.bodyRegular.copyWith(
        fontSize: 10,
        fontWeight: FontWeight.bold,
        color: AppColors.textSecondary,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildOperatorBadge(String op) {
    final Color color = op == 'orange' ? AppColors.orangeMoney : AppColors.moovMoney;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
      child: Text(
        op == 'orange' ? 'ORANGE' : 'MOOV',
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildRawSmsSection(String? rawSms) {
    if (rawSms == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _isRawSmsExpanded = !_isRawSmsExpanded),
          child: Row(
            children: [
              Text('VOIR LE SMS ORIGINAL', style: AppTypography.bodyRegular.copyWith(fontSize: 9, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
              Icon(_isRawSmsExpanded ? Icons.expand_less : Icons.expand_more, size: 14, color: AppColors.textMuted),
            ],
          ),
        ),
        if (_isRawSmsExpanded)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              rawSms,
              style: AppTypography.bodyRegular.copyWith(fontSize: 10, color: AppColors.textMuted, fontStyle: FontStyle.italic),
            ),
          ),
      ],
    );
  }
}
