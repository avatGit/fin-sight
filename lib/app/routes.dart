import 'package:flutter/material.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/transactions/transactions_screen.dart';
import '../features/transactions/add_transaction_screen.dart';
import '../features/simulator/simulator_screen.dart';
import '../features/goals/goals_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/contacts/contacts_screen.dart';
import '../features/contacts/contact_detail_screen.dart';
import '../features/assistant/assistant_screen.dart';
import '../features/transactions/sms_confirmation_screen.dart';

class Routes {
  static const String onboarding = '/onboarding';
  static const String dashboard = '/dashboard';
  static const String transactions = '/transactions';
  static const String addTransaction = '/add_transaction';
  static const String smsConfirmation = '/sms_confirmation';
  static const String simulator = '/simulator';
  static const String goals = '/goals';
  static const String contacts = '/contacts';
  static const String contactDetail = '/contact_detail';
  static const String assistant = '/assistant';
  static const String settings = '/settings';

  static final Map<String, WidgetBuilder> routes = {
    onboarding: (context) => const OnboardingScreen(),
    dashboard: (context) => const DashboardScreen(),
    transactions: (context) => const TransactionsScreen(),
    smsConfirmation: (context) => const SmsConfirmationScreen(),
    addTransaction: (context) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      return AddTransactionScreen(
        contactId: args?['contactId'] as String?,
        contactName: args?['name'] as String?,
      );
    },
    simulator: (context) => const SimulatorScreen(),
    goals: (context) => const GoalsScreen(),
    contacts: (context) => const ContactsScreen(),
    contactDetail: (context) {
      final id = ModalRoute.of(context)!.settings.arguments as String;
      return ContactDetailScreen(contactId: id);
    },
    settings: (context) => const SettingsScreen(),
    assistant: (context) => const AssistantScreen(),
  };
}
