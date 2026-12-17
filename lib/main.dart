import 'package:material_ui/material_ui.dart';

import 'calculation_home_page.dart';

void main() {
  runApp(const VolumeCalculatorApp());
}

class VolumeCalculatorApp extends StatelessWidget {
  const VolumeCalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ماشین حساب',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2196E8)),
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
      ),
      home: const CalculationHomePage(),
    );
  }
}
