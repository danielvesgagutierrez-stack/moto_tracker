import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/storage_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MotoTrackerApp());
}

class MotoTrackerApp extends StatefulWidget {
  const MotoTrackerApp({super.key});

  @override
  State<MotoTrackerApp> createState() => _MotoTrackerAppState();
}

class _MotoTrackerAppState extends State<MotoTrackerApp> {
  final _storage = StorageService();
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final mode = await _storage.loadThemeMode();
      if (!mounted) return;
      setState(() => _themeMode = mode);
    } catch (_) {
      // Keep system theme if storage is unavailable.
    }
  }

  Future<void> _changeTheme(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    try {
      await _storage.saveThemeMode(mode);
    } catch (_) {
      // Theme still changes for the current session.
    }
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF1E7F4F);
    return MaterialApp(
      title: 'Moto Tracker',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      home: HomeScreen(
        themeMode: _themeMode,
        onThemeModeChanged: _changeTheme,
      ),
    );
  }
}
