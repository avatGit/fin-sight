import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';

class SimulatorScreen extends StatelessWidget {
  const SimulatorScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Simulator')),
      body: const Center(child: Text('Simulator placeholder')),
    );
  }
}
