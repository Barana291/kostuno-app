import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/features/navigation/main_navigation_page.dart';

class KostenCheckApp extends StatelessWidget {
  const KostenCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KostenCheck',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const MainNavigationPage(),
    );
  }
}
