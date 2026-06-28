import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import 'routes.dart';

class BottomNavBar extends StatelessWidget {
  const BottomNavBar({Key? key, required this.currentRoute}) : super(key: key);

  final String currentRoute;

  void _onTap(BuildContext context, int index) {
    const routes = [
      Routes.dashboard,
      Routes.transactions,
      Routes.simulator,
      Routes.assistant,
      Routes.settings,
    ];
    final target = routes[index];
    if (target != currentRoute) {
      Navigator.pushReplacementNamed(context, target);
    }
  }

  @override
  Widget build(BuildContext context) {
    const routes = [
      Routes.dashboard,
      Routes.transactions,
      Routes.simulator,
      Routes.assistant,
      Routes.settings
    ];
    final selectedIndex = routes.indexOf(currentRoute);

    return Container(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.surfaceLight, width: 1),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: selectedIndex >= 0 ? selectedIndex : 0,
        onTap: (i) => _onTap(context, i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.background,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textMuted,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Aperçu',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Transactions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calculate_outlined),
            activeIcon: Icon(Icons.calculate),
            label: 'Simul.',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.smart_toy_outlined),
            activeIcon: Icon(Icons.smart_toy),
            label: 'IA',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: 'Param.',
          ),
        ],
      ),
    );
  }
}
