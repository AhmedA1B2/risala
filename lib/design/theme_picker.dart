import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/main.dart';
import 'package:risala/translation/translation.dart';
import 'package:risala/vars/colors.dart';

String themeName(int index) => switch (index) {
      1 => tr.themeNightSkyName,
      2 => tr.themeMinecraftNightName,
      3 => tr.themeOceanRainName,
      _ => tr.themeGoldName,
    };

/// Saves and applies a theme immediately; the whole app repaints live.
Future<void> applyTheme(int index) async {
  themeIndex = index;
  await sharedPref.setInt('myTheme', themeIndex);
}

/// Four swatches. Each one is a miniature of the theme: its ground, its
/// reading surface and its accent. Tapping applies the theme straight away.
class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key, this.onGround = false});

  final bool onGround;

  @override
  Widget build(BuildContext context) {
    final current = context.rs.index;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < risalaPalettes.length; i++)
          Expanded(
            child: _Swatch(
              index: i,
              selected: i == current,
              onGround: onGround,
              onTap: () {
                if (i == current) return;
                HapticFeedback.selectionClick();
                applyTheme(i);
              },
            ),
          ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.index,
    required this.selected,
    required this.onGround,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final bool onGround;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final swatch = paletteFor(index);
    final ring = onGround ? p.onGround : p.accent;
    final idleRing = onGround ? p.groundLine : p.line;
    final labelColor = onGround ? p.onGround : p.ink;

    return Semantics(
      button: true,
      selected: selected,
      label: themeName(index),
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: RSpace.xs),
          child: Column(
            children: [
              AnimatedContainer(
                duration: RMotion.base,
                curve: RMotion.curve,
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? ring : idleRing,
                    width: selected ? 2.4 : 1.2,
                  ),
                ),
                child: ClipOval(
                  child: Column(
                    children: [
                      Expanded(
                        flex: 5,
                        child: ColoredBox(
                          // Dark themes share a near-black ground, so their
                          // swatch shows the hue that tells them apart.
                          color: swatch.hasScene
                              ? swatch.wordHighlight
                              : swatch.ground,
                          child: Center(
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: swatch.onGround,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: ColoredBox(
                          color: swatch.surface,
                          child: Center(
                            child: Container(
                              width: 22,
                              height: 3,
                              decoration: BoxDecoration(
                                color: swatch.ink.withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: RSpace.sm),
              Text(
                themeName(index),
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: context.type.caption.copyWith(
                  color: selected
                      ? labelColor
                      : labelColor.withValues(alpha: 0.7),
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
