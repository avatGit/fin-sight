import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/models/category.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/services/export_service.dart';
import '../../shared/widgets/app_button.dart';

import 'package:flutter/foundation.dart' hide Category;
import '../../app/routes.dart';
import '../../core/services/sms_parser_service.dart';
import '../../core/providers/sms_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _phoneController = TextEditingController();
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
          _buildPhoneField(),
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
          _sectionTitle('Données'),
          AppButton(
            text: 'Exporter mes transactions (CSV)',
            backgroundColor: AppColors.surface,
            textColor: AppColors.textPrimary,
            onPressed: _handleExport,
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
              'Simuler SMS non reconnu',
              'Votre colis a été livré. Merci de votre confiance.',
              'DHL Express',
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

  Widget _buildOperatorSwitch(String name, bool value, Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(name, style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary)),
      value: value,
      onChanged: onChanged,
      activeColor: AppColors.accent,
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
      activeColor: AppColors.accent,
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
