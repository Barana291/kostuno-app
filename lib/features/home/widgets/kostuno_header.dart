import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';

class KostunoHeader extends StatelessWidget {
  const KostunoHeader({super.key});

  static const lightWordmarkAsset =
      'assets/branding/kostuno_header_wordmark_light.png';
  static const darkWordmarkAsset =
      'assets/branding/kostuno_header_wordmark_dark.png';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 320;

        return Column(
          key: const Key('kostuno-header'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              key: const Key('kostuno-brand-row'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: _Wordmark(
                        assetName: theme.brightness == Brightness.light
                            ? lightWordmarkAsset
                            : darkWordmarkAsset,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? AppSpacing.lg : AppSpacing.xl),
            Text(
              'Kosten einfach verstehen',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Wähle einen Rechner und erhalte einen klaren Überblick.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.assetName});

  static const _height = 32.0;
  static const _aspectRatio = 1052 / 400;

  final String assetName;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetName,
      key: const Key('kostuno-wordmark-image'),
      width: _height * _aspectRatio,
      height: _height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}
