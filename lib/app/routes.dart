import 'package:flutter/material.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/transactions/transactions_screen.dart';
import '../features/transactions/add_transaction_screen.dart';
// import '../features/simulator/simulator_screen.dart';
// import '../features/assistant/assistant_screen.dart';
// import '../features/settings/settings_screen.dart';

class Routes {
  static const String dashboard = '/dashboard';
  static const String transactions = '/transactions';
  static const String addTransaction = '/add_transaction';
  static const String simulator = '/simulator';
  static const String assistant = '/assistant';
  static const String settings = '/settings';

  static final Map<String, WidgetBuilder> routes = {
    dashboard: (context) => const DashboardScreen(),
    transactions: (context) => const TransactionsScreen(),
    addTransaction: (context) => const AddTransactionScreen(),
    // simulator: (context) => const SimulatorScreen(),
    // assistant: (context) => const AssistantScreen(),
    // settings: (context) => const SettingsScreen(),
  };
}
