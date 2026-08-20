import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';
import 'package:kostencheck/features/navigation/main_navigation_page.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';

class KostenCheckApp extends StatefulWidget {
  const KostenCheckApp({this.themeController, super.key});

  final AppThemeController? themeController;

  @override
  State<KostenCheckApp> createState() => _KostenCheckAppState();
}

class _KostenCheckAppState extends State<KostenCheckApp> {
  late final AppThemeController _themeController;
  late final bool _ownsController;
  late final TotalCostsController _totalCostsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.themeController == null;
    _themeController = widget.themeController ?? AppThemeController();
    _totalCostsController = TotalCostsController()..load();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _themeController.dispose();
    }
    _totalCostsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppThemeScope(
      controller: _themeController,
      child: ListenableBuilder(
        listenable: _themeController,
        builder: (context, child) => TotalCostsScope(
          controller: _totalCostsController,
          child: MaterialApp(
            title: 'Kostuno',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: _themeController.themeMode,
            home: child,
          ),
        ),
        child: const MainNavigationPage(),
      ),
    );
  }
}
