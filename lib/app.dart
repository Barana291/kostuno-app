import 'package:flutter/material.dart';
import 'package:kostencheck/features/navigation/main_navigation_page.dart';

class KostenCheckApp extends StatelessWidget {
  const KostenCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KostenCheck',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const MainNavigationPage(),
    );
  }
}
