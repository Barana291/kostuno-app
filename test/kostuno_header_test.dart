import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/core/theme/calculator_colors.dart';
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

  testWidgets('Header zeigt Kostuno-Wortmarke und Beta-Chip', (tester) async {
    await pumpHome(tester, theme: AppTheme.light);

    expect(find.byType(KostunoHeader), findsOneWidget);
    expect(find.byKey(const Key('kostuno-wordmark-image')), findsOneWidget);
    expect(find.text('ostuno'), findsNothing);
    expect(find.text('Beta'), findsOneWidget);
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

  testWidgets('Beta-Chip steht klein und rechts oben neben der Wortmarke', (
    tester,
  ) async {
    await pumpHome(tester, theme: AppTheme.light);

    final rowRect = tester.getRect(find.byKey(const Key('kostuno-brand-row')));
    final wordmarkRect = tester.getRect(
      find.byKey(const Key('kostuno-wordmark-image')),
    );
    final chipRect = tester.getRect(find.byKey(const Key('kostuno-beta-chip')));
    final betaLabelRect = tester.getRect(find.text('Beta'));
    final betaContainer = tester.widget<Container>(
      find.byKey(const Key('kostuno-beta-chip')),
    );

    expect(chipRect.height, 18);
    expect(chipRect.width - betaLabelRect.width, closeTo(10, 0.01));
    expect(chipRect.width, lessThan(64));
    expect(betaContainer.padding, const EdgeInsets.symmetric(horizontal: 5));
    expect(betaContainer.constraints?.minWidth, 0);
    expect(betaContainer.constraints?.maxWidth, double.infinity);
    expect(
      find.descendant(
        of: find.byKey(const Key('kostuno-beta-chip')),
        matching: find.byType(Chip),
      ),
      findsNothing,
    );
    expect(chipRect.top - rowRect.top, inInclusiveRange(2, 4));
    expect(rowRect.right - chipRect.right, inInclusiveRange(2, 4));
    expect(wordmarkRect.right, lessThan(chipRect.left));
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

  testWidgets('Beta-Chip verwendet Kostuno-Farben in Hell und Dunkel', (
    tester,
  ) async {
    await pumpHome(tester, theme: AppTheme.light);

    BoxDecoration chipDecoration() {
      return tester
              .widget<Container>(find.byKey(const Key('kostuno-beta-chip')))
              .decoration
          as BoxDecoration;
    }

    expect(
      chipDecoration().color,
      CalculatorColors.electricity(Brightness.light).background,
    );
    expect(
      tester.widget<Text>(find.text('Beta')).style?.color,
      AppTheme.light.colorScheme.primary,
    );

    await pumpHome(tester, theme: AppTheme.dark);

    expect(
      chipDecoration().color,
      CalculatorColors.electricity(Brightness.dark).background,
    );
    expect(
      tester.widget<Text>(find.text('Beta')).style?.color,
      CalculatorColors.electricity(Brightness.dark).foreground,
    );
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
    final chipRect = tester.getRect(find.byKey(const Key('kostuno-beta-chip')));

    expect(wordmarkRect.left, greaterThanOrEqualTo(headerRect.left));
    expect(chipRect.right, lessThanOrEqualTo(headerRect.right));
    expect(wordmarkRect.right, lessThan(chipRect.left));
  });
}
