import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MotoTrackerApp());
}

class MotoTrackerApp extends StatelessWidget {
  const MotoTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF1E7F4F);
    return MaterialApp(
      title: 'Moto Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
