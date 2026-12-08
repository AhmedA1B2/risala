import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:risala/Notifications/notification_service.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/theme_picker.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/main.dart';
import 'package:risala/main_view/main_view.dart';
import 'package:risala/translation/translation.dart';

/// First launch. Three choices on one screen — language, narration, look —
/// each applied as it is tapped, then straight into the app. Nothing here is
/// final: all three live in Settings.
class CustomChooseLangView extends StatefulWidget {
  const CustomChooseLangView({super.key});

  @override
  State<CustomChooseLangView> createState() => _CustomChooseLangViewState();
}

class _CustomChooseLangViewState extends State<CustomChooseLangView> {
  String riwoya = sharedPref.getString("riwoya") ?? "hafs";

  Future<void> _setLanguage(String code) async {
    if (code == appLanguage) return;
    HapticFeedback.selectionClick();
    await sharedPref.setString("selectedValue", code);
    await ensureTranslation();
    await NotificationService.instance.loadAllTranslations();
    appSettingsNotifier.value++;
    if (mounted) setState(() {});
  }

  Future<void> _start() async {
    await sharedPref.setString("riwoya", riwoya);
    await sharedPref.setString(
      "selectedValue2",
      riwoya == "qaloun" ? RFont.quranQaloun : RFont.quranHafs,
    );
    await sharedPref.setString("selectedValue", appLanguage);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const MainView()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayForGround(p),
      child: Scaffold(
        backgroundColor: p.ground,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const ThemeScene(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    RSpace.xxl,
                    top + RSpace.xxxl,
                    RSpace.xxl,
                    RSpace.xxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OctagramBadge(
                        size: 52,
                        color: p.onGround,
                        strokeWidth: 1.6,
                        child: Icon(
                          Icons.menu_book_rounded,
                          color: p.onGround,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: RSpace.lg),
                      Text(
                        S.welcomeTitle,
                        style: t.display.copyWith(color: p.onGround),
                      ),
                      const SizedBox(height: RSpace.xs),
                      Text(
                        S.welcomeBody,
                        style: t.body.copyWith(color: p.onGroundMuted),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(RRadius.sheet),
                    ),
                    child: ColoredBox(
                      color: p.surface,
                      child: Column(
                        children: [
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.only(
                                top: RSpace.sm,
                                bottom: RSpace.lg,
                              ),
                              children: [
                                SectionLabel(
                                  S.language,
                                  padding: const EdgeInsets.fromLTRB(
                                    RSpace.gutter,
                                    RSpace.lg,
                                    RSpace.gutter,
                                    RSpace.md,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: RSpace.gutter,
                                  ),
                                  child: Wrap(
                                    spacing: RSpace.sm,
                                    runSpacing: RSpace.sm,
                                    children: [
                                      for (final lang in appLanguages)
                                        _LanguageChip(
                                          label: lang.name,
                                          selected: lang.code == appLanguage,
                                          onTap: () => _setLanguage(lang.code),
                                        ),
                                    ],
                                  ),
                                ),
                                SectionLabel(S.narration),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: RSpace.gutter,
                                  ),
                                  child: RSegmented<String>(
                                    value: riwoya,
                                    onChanged: (v) =>
                                        setState(() => riwoya = v),
                                    options: [
                                      (
                                        value: "hafs",
                                        label: tr.hafsNarration,
                                        icon: null
                                      ),
                                      (
                                        value: "qaloun",
                                        label: tr.qaloonNarration,
                                        icon: null
                                      ),
                                    ],
                                  ),
                                ),
                                SectionLabel(tr.appearance),
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: RSpace.md,
                                  ),
                                  child: ThemePicker(),
                                ),
                              ],
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: p.surface,
                              border: Border(top: BorderSide(color: p.line)),
                            ),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                RSpace.gutter,
                                RSpace.md,
                                RSpace.gutter,
                                bottom + RSpace.md,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    S.changeLater,
                                    textAlign: TextAlign.center,
                                    style: t.caption,
                                  ),
                                  const SizedBox(height: RSpace.md),
                                  RButton(label: S.start, onPressed: _start),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageChip extends StatelessWidget {
  const _LanguageChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? p.primary : p.surfaceRaised,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? p.primary : p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: RSpace.lg,
                vertical: RSpace.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: context.type.label.copyWith(
                      fontSize: 15,
                      color: selected ? p.onPrimary : p.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
