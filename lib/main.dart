import 'package:flutter/material.dart';
import 'package:kostencheck/app.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeController = await AppThemeController.load();
  runApp(KostenCheckApp(themeController: themeController));
}
