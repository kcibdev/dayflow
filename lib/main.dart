import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'db/app_database.dart';
import 'providers/category_provider.dart';
import 'providers/task_provider.dart';
import 'screens/settings_screen.dart';
import 'screens/today_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite database instance
  await AppDatabase.instance.database;

  // Load saved theme preference
  final prefs = await SharedPreferences.getInstance();
  final savedThemeStr = prefs.getString('theme_mode');
  if (savedThemeStr != null) {
    if (savedThemeStr == 'light') {
      appThemeModeNotifier.value = ThemeMode.light;
    } else if (savedThemeStr == 'dark') {
      appThemeModeNotifier.value = ThemeMode.dark;
    } else {
      appThemeModeNotifier.value = ThemeMode.system;
    }
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CategoryProvider()..loadCategories()),
        ChangeNotifierProvider(create: (_) => TaskProvider()..init()),
      ],
      child: const DayFlowApp(),
    ),
  );
}

class DayFlowApp extends HookWidget {
  const DayFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Listen to theme changes reactively using flutter_hooks
    final currentThemeMode = useListenable(appThemeModeNotifier).value;

    return MaterialApp(
      title: 'DayFlow — Smart Daily Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: currentThemeMode,
      home: const TodayScreen(),
    );
  }
}
