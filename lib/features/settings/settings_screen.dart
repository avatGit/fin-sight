import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/models/category.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/services/export_service.dart';
import '../../shared/widgets/app_button.dart';
import 'unknown_sms_screen.dart';
import 'package:uuid/uuid.dart';

import 'package:flutter/foundation.dart' hide Category;
import '../../app/routes.dart';
import '../../core/services/sms_parser_service.dart';
import '../../core/providers/sms_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  bool _useOrange = true;
  bool _useMoov = true;
  bool _alertsEnabled = true;
  int _thresholdOrange = 100000; // 1000 FCFA
  int _thresholdMoov = 100000;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    final box = Hive.box('settings');
    setState(() {
      _phoneController.text = box.get('userPhone', defaultValue: '');
      _nameController.text = box.get('userName', defaultValue: '');
      _useOrange = box.get('useOrange', defaultValue: true);
      _useMoov = box.get('useMoov', defaultValue: true);
      _alertsEnabled = box.get('alerts_enabled', defaultValue: true);
      _thresholdOrange = box.get('alert_threshold_orange', defaultValue: 100000);
      _thresholdMoov = box.get('alert_threshold_moov', defaultValue: 100000);
    });
  }

  void _saveSetting(String key, dynamic value) {
    Hive.box('settings').put(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Paramètres', style: AppTypography.headingMedium),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _sectionTitle('Profil'),
          _buildNameField(),
          const SizedBox(height: AppSpacing.sm),
          _buildPhoneField(),
          const SizedBox(height: AppSpacing.lg),
          _sectionTitle('Assistant IA'),
          _buildAiProviderSelector(),
          const SizedBox(height: AppSpacing.sm),
          _buildActiveApiKeyField(),
          const SizedBox(height: AppSpacing.lg),
          _sectionTitle('Opérateurs'),
          _buildOperatorSwitch('Orange Money', _useOrange, (v) {
            setState(() => _useOrange = v);
            _saveSetting('useOrange', v);
          }),
          _buildOperatorSwitch('Moov Money', _useMoov, (v) {
            setState(() => _useMoov = v);
            _saveSetting('useMoov', v);
          }),
          const SizedBox(height: AppSpacing.lg),
          _sectionTitle('Alertes de solde'),
          _buildAlertSwitch(),
          if (_alertsEnabled) ...[
            _buildThresholdSlider('Seuil Orange Money', _thresholdOrange, (v) {
              final val = (v * 100).round();
              setState(() => _thresholdOrange = val);
              _saveSetting('alert_threshold_orange', val);
            }),
            _buildThresholdSlider('Seuil Moov Money', _thresholdMoov, (v) {
              final val = (v * 100).round();
              setState(() => _thresholdMoov = val);
              _saveSetting('alert_threshold_moov', val);
            }),
          ],
          const SizedBox(height: AppSpacing.xl),
          _sectionTitle('Catégories'),
          _buildCategoryManager(),
          const SizedBox(height: AppSpacing.xl),
          _sectionTitle('Données'),
          AppButton(
            text: 'Exporter mes transactions (CSV)',
            backgroundColor: AppColors.surface,
            textColor: AppColors.textPrimary,
            onPressed: _handleExport,
          ),
          const SizedBox(height: AppSpacing.md),
          _buildUnknownSmsButton(),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            text: '⚠️  Remettre à zéro toutes les données',
            backgroundColor: AppColors.danger.withValues(alpha: 0.15),
            textColor: AppColors.danger,
            onPressed: _handleResetData,
          ),
          if (kDebugMode) ...[
            const SizedBox(height: AppSpacing.xl),
            _sectionTitle('Tests développeur'),
            _debugSmsButton(
              'Simuler SMS Orange — Envoi',
              'Cher client, vous avez transfere 202.00 FCFA au numero 67833586,AUBIN ARNAUD RELWENDE. Votre solde est de 3648.375 FCFA. ID Trans: PP260611.2118.68188342. Orange Money BF',
              'Orange Money BF',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS Orange — Réception',
              'Vous avez recu 500.00 FCFA du 05141257,AbdoulAziz. Le solde de votre compte est de 4987.875 FCFA Trans ID: PP260611.1904.86741381.',
              'Orange Money BF',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS Moov — Envoi',
              'Transfert National reussi pour DJENEBA DIABATE.\nNuméro de mobile: 22671882939\nMontant: 400,00 FCFA\nFrais: 0,00 FCFA\nTotal: 400,00 FCFA\nDate: 07/01/2026 13:48:47\nTID: DA704TP78M\nSolde: 558,00 FCFA',
              'MOOV Money',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS Orange — Coffre Fort',
              'Vous avez transfere 129.00 FCFA vers votre Coffre Fort. Solde Coffre Fort : 429.0 FCFA. Solde Normal:4000.375 FCFA. ID Tran: IR260611.2013.25789810.',
              'Orange Money BF',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS non reconnu (Orange)',
              'Votre colis a été livré. Merci de votre confiance.',
              'Orange Money BF',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS non reconnu (DHL)',
              'Votre colis a été livré. Merci de votre confiance.',
              'DHL Express',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS Orange — Forfait Internet',
              'Votre paiement de 1000.00 FCFA a Forfait Internet a ete effectue avec succes. Votre solde est de : 2648.375 FCFA. Trans id: MP260612.1117.95760059.',
              'Orange Money BF',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS Orange — Transfert code',
              'Votre transfert de 5000.00 FCFA au numéro 70123456. Le code de retrait est 1234. Votre solde est de 3000.00 FCFA. ID Trans: TC260615.1000.12345678.',
              'Orange Money BF',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS Orange — Intl reçu',
              'Transfert d argent de 4078 FCFA recu du +18734555260 (Canada). Nouveau solde OM : 6445.675 FCFA. ID : ad36a8e8. Orange Money vous remercie.',
              'Orange Money BF',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS Moov — Dépôt agent',
              "Depot d'argent reussi aupres de: SAWADOGO PAUL | Montant: 5 000,00 FCFA | Date: 15/07/2026 10:00:00 | TID: DA123ABC | Solde: 5 558,00 FCFA",
              'MOOV Money',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS Moov — Paiement marchand',
              'Paiement reussi aupres du marchand PHARMACIE CENTRALE\nMontant: 2 500,00 FCFA\nFrais: 0,00 FCFA\nTotal: 2 500,00 FCFA | Date: 15/07/2026 11:00:00 | TID: MP456DEF | Solde: 3 058,00 FCFA',
              'MOOV Money',
            ),
            const SizedBox(height: AppSpacing.sm),
            _debugSmsButton(
              'Simuler SMS Moov — Facture ONEA',
              'Paiement réussi pour la facture ONEA. Montant total: 3 000,00 FCFA. Frais: 0,00 FCFA. Date: 15/07/2026. TID: ON789GHI. Solde: 2 000,00 FCFA.',
              'MOOV Money',
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          Center(
            child: Text(
              'FinSight v1.0.0\nFait avec ❤️ au Burkina Faso',
              textAlign: TextAlign.center,
              style: AppTypography.bodyRegular.copyWith(fontSize: 10, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        title.toUpperCase(),
        style: AppTypography.bodyRegular.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: AppColors.accent,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildNameField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: TextField(
        controller: _nameController,
        textCapitalization: TextCapitalization.words,
        onChanged: (v) => _saveSetting('userName', v),
        decoration: const InputDecoration(
          labelText: 'Prénom',
          border: InputBorder.none,
          hintText: 'ex: Abdoul',
        ),
      ),
    );
  }

  Widget _buildPhoneField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: TextField(
        controller: _phoneController,
        keyboardType: TextInputType.phone,
        onChanged: (v) => _saveSetting('userPhone', v),
        decoration: const InputDecoration(
          labelText: 'Numéro de téléphone',
          border: InputBorder.none,
          hintText: 'ex: 70XXXXXX',
        ),
      ),
    );
  }

  Widget _buildAiProviderSelector() {
    final box = Hive.box('settings');
    final String current = box.get('ai_provider', defaultValue: 'claude');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: current,
          isExpanded: true,
          dropdownColor: AppColors.surface,
          items: const [
            DropdownMenuItem(value: 'claude', child: Text('Anthropic Claude')),
            DropdownMenuItem(value: 'gemini', child: Text('Google Gemini')),
            DropdownMenuItem(value: 'deepseek', child: Text('DeepSeek')),
          ],
          onChanged: (v) {
            if (v != null) {
              setState(() => _saveSetting('ai_provider', v));
            }
          },
        ),
      ),
    );
  }

  Widget _buildActiveApiKeyField() {
    final box = Hive.box('settings');
    final String provider = box.get('ai_provider', defaultValue: 'claude');

    String label = '';
    String keyName = '';

    switch (provider) {
      case 'claude':
        label = 'Clé API Anthropic (Claude)';
        keyName = 'claude_api_key';
        break;
      case 'gemini':
        label = 'Clé API Google (Gemini)';
        keyName = 'gemini_api_key';
        break;
      case 'deepseek':
        label = 'Clé API DeepSeek';
        keyName = 'deepseek_api_key';
        break;
    }

    final controller = TextEditingController(text: box.get(keyName, defaultValue: ''));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: TextField(
        controller: controller,
        obscureText: true,
        onChanged: (v) => _saveSetting(keyName, v),
        decoration: InputDecoration(
          labelText: label,
          border: InputBorder.none,
          suffixIcon: const Icon(Icons.vpn_key, color: AppColors.textMuted),
        ),
      ),
    );
  }

  Widget _buildOperatorSwitch(String name, bool value, Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(name, style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary)),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.accent,
    );
  }

  Widget _buildAlertSwitch() {
    return SwitchListTile(
      title: Text('Activer les alertes',
          style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary)),
      value: _alertsEnabled,
      onChanged: (v) {
        setState(() => _alertsEnabled = v);
        _saveSetting('alerts_enabled', v);
      },
      activeThumbColor: AppColors.accent,
    );
  }

  Widget _buildThresholdSlider(String name, int value, Function(double) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(name, style: AppTypography.bodyRegular),
            Text('${(value / 100).toStringAsFixed(0)} FCFA',
                style: AppTypography.amountSmall.copyWith(fontSize: 12, color: AppColors.accent)),
          ],
        ),
        Slider(
          value: (value / 100).clamp(0, 10000).toDouble(),
          min: 0,
          max: 10000,
          divisions: 20,
          onChanged: onChanged,
          activeColor: AppColors.accent,
        ),
        Text(
          'Tu seras notifié quand ton solde passe sous ce montant',
          style: AppTypography.bodyRegular.copyWith(fontSize: 10, color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }

  void _handleExport() {
    final transactions = ref.read(transactionsProvider).value ?? [];
    final categoriesBox = Hive.box<Category>('categories');
    final Map<String, Category> categories = {for (var c in categoriesBox.values) c.id: c};
    ExportService.exportTransactions(transactions: transactions, categories: categories);
  }

  Future<void> _handleResetData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Remettre à zéro ?', style: AppTypography.headingMedium),
        content: Text(
          'Toutes tes transactions, contacts, soldes et paramètres seront supprimés définitivement. Cette action est irréversible.',
          style: AppTypography.bodyRegular,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Tout effacer', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await Hive.box<dynamic>('transactions').clear();
    await Hive.box<dynamic>('contacts').clear();
    await Hive.box<dynamic>('balances').clear();
    await Hive.box<dynamic>('goals').clear();
    await Hive.box('unknown_sms').clear();
    await Hive.box('chats').clear();
    final settings = Hive.box('settings');
    await settings.clear();
    // Réinitialiser les catégories par défaut
    final catBox = Hive.box<Category>('categories');
    await catBox.clear();
    await catBox.put('food', Category(id: 'food', name: 'Nourriture', icon: '🍲', color: '#E8A020'));
    await catBox.put('transport', Category(id: 'transport', name: 'Transport', icon: '🛵', color: '#58A6FF'));
    await catBox.put('health', Category(id: 'health', name: 'Santé', icon: '💊', color: '#E05252'));
    await catBox.put('housing', Category(id: 'housing', name: 'Logement', icon: '🏠', color: '#2EA86A'));
    await catBox.put('telecom', Category(id: 'telecom', name: 'Télécoms', icon: '📱', color: '#8B949E'));
    await catBox.put('electricity', Category(id: 'electricity', name: 'Électricité', icon: '⚡', color: '#F5C842'));
    await catBox.put('water', Category(id: 'water', name: 'Eau', icon: '💧', color: '#58A6FF'));
    await catBox.put('entertain', Category(id: 'entertain', name: 'Divertissement', icon: '🎉', color: '#FF6600'));
    await catBox.put('saving', Category(id: 'saving', name: 'Épargne', icon: '🏦', color: '#2EA86A'));
    await catBox.put('general', Category(id: 'general', name: 'Général', icon: '📦', color: '#484F58'));
    await catBox.put('internal', Category(id: 'internal', name: 'Transfert interne', icon: '🔄', color: '#484F58'));

    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, Routes.onboarding, (_) => false);
    }
  }

  Widget _buildUnknownSmsButton() {
    return ValueListenableBuilder(
      valueListenable: Hive.box('unknown_sms').listenable(),
      builder: (context, box, _) {
        final count = box.length;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          tileColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          leading: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.sms_failed_outlined, color: AppColors.textSecondary),
              if (count > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle),
                    child: Text('$count',
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
          title: Text('SMS non reconnus',
              style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary)),
          subtitle: Text(
            count == 0 ? 'Aucun SMS non reconnu' : '$count SMS à analyser',
            style: AppTypography.bodyRegular
                .copyWith(fontSize: 12, color: count > 0 ? AppColors.danger : AppColors.textMuted),
          ),
          trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UnknownSmsScreen()),
          ),
        );
      },
    );
  }

  Widget _buildCategoryManager() {
    return ValueListenableBuilder(
      valueListenable: Hive.box<Category>('categories').listenable(),
      builder: (context, box, _) {
        final customCats = box.values.where((c) =>
            !['food','transport','health','housing','telecom','electricity',
             'water','entertain','saving','general','internal'].contains(c.id)).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (customCats.isNotEmpty) ...[
              ...customCats.map((cat) => _buildCategoryTile(cat)),
              const SizedBox(height: AppSpacing.sm),
            ],
            OutlinedButton.icon(
              onPressed: () => _showAddCategoryDialog(),
              icon: const Icon(Icons.add, color: AppColors.accent),
              label: Text('Créer une catégorie',
                  style: AppTypography.bodyRegular.copyWith(color: AppColors.accent)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.accent),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryTile(Category cat) {
    final color = _hexToColor(cat.color);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
            child: Center(child: Text(cat.icon, style: const TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(cat.name,
                style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary)),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
            onPressed: () async {
              await Hive.box<Category>('categories').delete(cat.id);
            },
          ),
        ],
      ),
    );
  }

  void _showAddCategoryDialog() {
    final nameCtrl = TextEditingController();
    final emojiCtrl = TextEditingController(text: '📦');
    Color selectedColor = const Color(0xFFE8A020);

    final List<Color> palette = [
      const Color(0xFFE8A020), const Color(0xFF58A6FF), const Color(0xFFE05252),
      const Color(0xFF2EA86A), const Color(0xFF8B949E), const Color(0xFFF5C842),
      const Color(0xFFFF6600), const Color(0xFF9C59FF), const Color(0xFFFF4D8F),
      const Color(0xFF00C9A7), const Color(0xFFFFB347), const Color(0xFF484F58),
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('Nouvelle catégorie', style: AppTypography.headingMedium),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Nom de la catégorie',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: emojiCtrl,
                  style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary, fontSize: 24),
                  decoration: const InputDecoration(
                    labelText: 'Emoji (icône)',
                    border: OutlineInputBorder(),
                    hintText: 'ex: 🎯',
                  ),
                  maxLength: 2,
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Couleur', style: AppTypography.bodyRegular.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: palette.map((c) {
                    final isSelected = c == selectedColor;
                    return GestureDetector(
                      onTap: () => setDialogState(() => selectedColor = c),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                          boxShadow: isSelected
                              ? [BoxShadow(color: c.withValues(alpha: 0.6), blurRadius: 6)]
                              : null,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white, size: 18)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final emoji = emojiCtrl.text.trim();
                if (name.isEmpty) return;
                final id = const Uuid().v4();
                final colorHex = '#${selectedColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
                final cat = Category(id: id, name: name, icon: emoji.isEmpty ? '📦' : emoji, color: colorHex);
                await Hive.box<Category>('categories').put(id, cat);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text('Créer', style: TextStyle(color: AppColors.accent)),
            ),
          ],
        ),
      ),
    );
  }

  Color _hexToColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppColors.accent;
    }
  }

  Widget _debugSmsButton(String label, String body, String sender) {
    return AppButton(
      text: label,
      backgroundColor: AppColors.surfaceLight,
      textColor: AppColors.textSecondary,
      onPressed: () async {
        final tx = await SmsParserService.parseSms(body, sender);
        if (tx != null) {
          ref.read(pendingSmsProvider.notifier).state = [tx];
          if (mounted) {
            Navigator.pushNamed(context, Routes.smsConfirmation);
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('SMS non reconnu par le parser')),
            );
          }
        }
      },
    );
  }


}
