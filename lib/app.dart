import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';
import 'package:kostencheck/features/navigation/main_navigation_page.dart';

class KostenCheckApp extends StatefulWidget {
  const KostenCheckApp({this.themeController, super.key});

  final AppThemeController? themeController;

  @override
  State<KostenCheckApp> createState() => _KostenCheckAppState();
}

class _KostenCheckAppState extends State<KostenCheckApp> {
  late final AppThemeController _themeController;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.themeController == null;
    _themeController = widget.themeController ?? AppThemeController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _themeController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppThemeScope(
      controller: _themeController,
      child: ListenableBuilder(
        listenable: _themeController,
        builder: (context, child) => MaterialApp(
          title: 'KostenCheck',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _themeController.themeMode,
          home: child,
        ),
        child: const MainNavigationPage(),
      ),
    );
  }
}
