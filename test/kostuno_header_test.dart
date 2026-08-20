import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/features/home/home_page.dart';
import 'package:kostencheck/features/home/widgets/kostuno_header.dart';

void main() {
  Future<void> pumpHome(
    WidgetTester tester, {
    required ThemeData theme,
    TextScaler textScaler = TextScaler.noScaling,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          );
        },
        home: const HomePage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Header zeigt die Kostuno-Wortmarke ohne Beta-Hinweis', (
    tester,
  ) async {
    await pumpHome(tester, theme: AppTheme.light);

    expect(find.byType(KostunoHeader), findsOneWidget);
    expect(find.byKey(const Key('kostuno-wordmark-image')), findsOneWidget);
    expect(find.text('ostuno'), findsNothing);
    expect(find.text('Beta'), findsNothing);
    expect(find.text('Kosten einfach verstehen'), findsOneWidget);
    expect(
      find.text('Wähle einen Rechner und erhalte einen klaren Überblick.'),
      findsOneWidget,
    );

    final wordmark = tester.widget<Image>(
      find.byKey(const Key('kostuno-wordmark-image')),
    );
    expect(wordmark.image, isA<AssetImage>());
    expect(
      (wordmark.image as AssetImage).assetName,
      KostunoHeader.lightWordmarkAsset,
    );
  });

  testWidgets('Header verwendet je Theme die passende einzelne Wortmarke', (
    tester,
  ) async {
    await pumpHome(tester, theme: AppTheme.light);

    Image wordmark() =>
        tester.widget<Image>(find.byKey(const Key('kostuno-wordmark-image')));

    expect(wordmark().width, closeTo(84.16, 0.01));
    expect(wordmark().height, 32);
    expect(wordmark().fit, BoxFit.contain);
    expect(wordmark().filterQuality, FilterQuality.high);
    expect(
      (wordmark().image as AssetImage).assetName,
      KostunoHeader.lightWordmarkAsset,
    );
    expect(find.text('ostuno'), findsNothing);
    expect(
      find.byWidgetPredicate((widget) {
        return widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/branding/kostuno_play_store_icon_512.png';
      }),
      findsNothing,
    );

    await pumpHome(tester, theme: AppTheme.dark);

    expect(
      (wordmark().image as AssetImage).assetName,
      KostunoHeader.darkWordmarkAsset,
    );
    expect(find.text('ostuno'), findsNothing);
  });

  testWidgets('Header bleibt auf kleinem Display mit großer Schrift stabil', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await pumpHome(
      tester,
      theme: AppTheme.light,
      textScaler: const TextScaler.linear(2.5),
    );

    expect(tester.takeException(), isNull);

    final headerRect = tester.getRect(find.byKey(const Key('kostuno-header')));
    final wordmarkRect = tester.getRect(
      find.byKey(const Key('kostuno-wordmark-image')),
    );

    expect(wordmarkRect.left, greaterThanOrEqualTo(headerRect.left));
    expect(wordmarkRect.right, lessThanOrEqualTo(headerRect.right));
    expect(find.text('Beta'), findsNothing);
  });
}
