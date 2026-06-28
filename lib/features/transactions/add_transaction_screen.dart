import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/models/category.dart';
import '../../core/models/transaction.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../shared/widgets/app_button.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _type = 'expense';
  DateTime _date = DateTime.now();
  String _categoryId = 'general';
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  void _loadCategories() {
    final box = Hive.box<Category>('categories');
    setState(() {
      _categories = box.values.toList();
      if (_categories.isNotEmpty && _categoryId == 'general') {
        // keep general or pick first if not exists
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    
    final amount = double.tryParse(_amountController.text);
    if (amount == null) return;

    final box = Hive.box<Transaction>('transactions');
    final newTx = Transaction(
      id: const Uuid().v4(),
      amount: amount,
      type: _type,
      categoryId: _categoryId,
      date: _date,
      description: _descriptionController.text,
      source: 'manual',
    );
    
    await box.add(newTx);
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTypeSelector(),
                      const SizedBox(height: AppSpacing.lg),
                      _buildLabel('Montant'),
                      TextFormField(
                        controller: _amountController,
                        style: AppTypography.amountLarge.copyWith(color: AppColors.accent),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          hintText: '0 FCFA',
                          border: InputBorder.none,
                          suffixText: 'FCFA',
                        ),
                        validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
                      ),
                      const Divider(color: AppColors.surfaceLight),
                      const SizedBox(height: AppSpacing.lg),
                      _buildLabel('Description'),
                      TextFormField(
                        controller: _descriptionController,
                        style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          hintText: 'Ex: Dîner restaurant',
                          border: InputBorder.none,
                        ),
                      ),
                      const Divider(color: AppColors.surfaceLight),
                      const SizedBox(height: AppSpacing.lg),
                      _buildLabel('Catégorie'),
                      _buildCategorySelector(),
                      const Divider(color: AppColors.surfaceLight),
                      const SizedBox(height: AppSpacing.lg),
                      _buildDatePicker(),
                      const SizedBox(height: AppSpacing.xxl),
                      AppButton(
                        text: 'Enregistrer la transaction',
                        onPressed: _save,
                      ).animate().fadeIn(delay: 200.ms).scale(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: AppColors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text('Nouvelle transaction', style: AppTypography.headingMedium),
        ],
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label.toUpperCase(),
      style: AppTypography.bodyRegular.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: AppColors.textSecondary,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Row(
      children: [
        _typeButton('Dépense', 'expense', AppColors.danger),
        const SizedBox(width: AppSpacing.md),
        _typeButton('Revenu', 'income', AppColors.success),
      ],
    );
  }

  Widget _buildCategorySelector() {
    return DropdownButtonFormField<String>(
      value: _categoryId,
      dropdownColor: AppColors.surface,
      decoration: const InputDecoration(border: InputBorder.none),
      items: _categories.map((cat) {
        return DropdownMenuItem(
          value: cat.id,
          child: Row(
            children: [
              Text(cat.icon),
              const SizedBox(width: AppSpacing.sm),
              Text(cat.name, style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary)),
            ],
          ),
        );
      }).toList(),
      onChanged: (v) => setState(() => _categoryId = v ?? 'general'),
    );
  }

  Widget _typeButton(String label, String value, Color color) {
    final isSelected = _type == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _type = value),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.2) : AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? color : Colors.transparent,
              width: 2,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTypography.bodyRegular.copyWith(
              color: isSelected ? color : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _date,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
        );
        if (picked != null) setState(() => _date = picked);
      },
      child: Row(
        children: [
          const Icon(Icons.calendar_today, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: AppSpacing.md),
          Text(
            '${_date.day}/${_date.month}/${_date.year}',
            style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary),
          ),
          const Spacer(),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
