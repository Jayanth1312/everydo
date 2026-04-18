import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';

class EveryDoApp extends StatefulWidget {
  const EveryDoApp({super.key});

  @override
  State<EveryDoApp> createState() => _EveryDoAppState();
}

class _EveryDoAppState extends State<EveryDoApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'everydo',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
