import 'package:flutter/foundation.dart';

enum AppFeature { backup, exportCsv, exportPdf, advancedAnalytics }

class FeatureAccess {
  const FeatureAccess({required this.previewEnabled});

  factory FeatureAccess.developmentPreview() =>
      const FeatureAccess(previewEnabled: kDebugMode);

  final bool previewEnabled;

  bool canUse(AppFeature feature) => previewEnabled;
}
