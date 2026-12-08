import 'package:flutter/material.dart';
import 'package:risala/Notifications/notification_service.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/theme_picker.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/main.dart';
import 'package:risala/menu/views/contact_developer_page.dart';
import 'package:risala/my_views/quran/custom/custom_surah_page.dart';
import 'package:risala/my_views/quran/custom/custom_surah_page_for_ss.dart';
import 'package:risala/translation/translation.dart';
import 'package:risala/vars/texts.dart';

/// Settings. Everything applies the moment it is changed, so there is no
/// Save button to forget and nothing to confirm.
class Menu extends StatefulWidget {
  const Menu({super.key});

  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> {
  String get _riwoya => sharedPref.getString('riwoya') ?? 'hafs';
  int get _layout {
    final v = sharedPref.getInt('sizeOfTextBar') ?? 1;
    return (v == 2 || v == 3) ? v : 1;
  }

  bool get _translucent => sharedPref.getBool('checkboxValue') ?? false;

  void _notify() {
    appSettingsNotifier.value++;
    if (mounted) setState(() {});
  }

  Future<void> _setLanguage(String code) async {
    if (code == appLanguage) return;
    await sharedPref.setString('selectedValue', code);
    await ensureTranslation();
    await NotificationService.instance.loadAllTranslations();
    _notify();
  }

  Future<void> _setRiwoya(String value) async {
    if (value == _riwoya) return;
    final font = value == 'qaloun' ? RFont.quranQaloun : RFont.quranHafs;
    await sharedPref.setString('riwoya', value);
    await sharedPref.setString('selectedValue2', font);
    quranfontFamily = font;
    clearSurahCache();
    clearSurahCacheForSs();
    _notify();
  }

  Future<void> _setLayout(int value) async {
    await sharedPref.setInt('sizeOfTextBar', value);
    _notify();
  }

  Future<void> _setTranslucent(bool value) async {
    await sharedPref.setBool('checkboxValue', value);
    _notify();
  }

  void _setTitleSize(double v) {
    setState(() => mytitlefontSize = v);
  }

  void _setVerseSize(double v) {
    setState(() => quranfontSize = v);
  }

  Future<void> _commitSizes() async {
    await sharedPref.setDouble('valueOfSize', mytitlefontSize);
    await sharedPref.setDouble('valueOfSize2', quranfontSize);
    _notify();
  }

  Future<void> _pickLanguage() {
    return showRisalaSheet<void>(
      context: context,
      title: S.language,
      builder: (ctx) => ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: RSpace.xxl),
        itemCount: appLanguages.length,
        separatorBuilder: (_, __) => const RDivider(),
        itemBuilder: (_, i) {
          final lang = appLanguages[i];
          return RRow(
            title: lang.name,
            selected: lang.code == appLanguage,
            onTap: () {
              Navigator.of(ctx).pop();
              _setLanguage(lang.code);
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final currentLanguage = appLanguages
        .firstWhere(
          (l) => l.code == appLanguage,
          orElse: () => appLanguages.first,
        )
        .name;

    return Scaffold(
      appBar: AppBar(title: Text(S.settings)),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + RSpace.xxxl,
        ),
        children: [
          // ---------------------------------------------------- Appearance
          SectionLabel(
            tr.appearance,
            padding: const EdgeInsets.fromLTRB(
              RSpace.gutter,
              RSpace.md,
              RSpace.gutter,
              RSpace.md,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: RSpace.md),
            child: ThemePicker(),
          ),
          const SizedBox(height: RSpace.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: RSpace.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.surahLayout, style: t.body),
                const SizedBox(height: RSpace.sm),
                RSegmented<int>(
                  value: _layout,
                  onChanged: _setLayout,
                  options: [
                    (
                      value: 1,
                      label: S.layoutList,
                      icon: Icons.view_agenda_outlined
                    ),
                    (
                      value: 2,
                      label: S.layoutGrid,
                      icon: Icons.grid_view_rounded
                    ),
                    (
                      value: 3,
                      label: S.layoutCompact,
                      icon: Icons.apps_rounded
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: RSpace.sm),
          RRow(
            title: S.translucentBar,
            subtitle: S.translucentBarHint,
            onTap: () => _setTranslucent(!_translucent),
            trailing: Switch.adaptive(
              value: _translucent,
              onChanged: _setTranslucent,
              activeTrackColor: p.accent,
            ),
          ),

          // ------------------------------------------------------- Reading
          SectionLabel(S.reading),
          RRow(
            title: S.language,
            icon: Icons.language_rounded,
            trailing: Text(currentLanguage, style: t.bodyMuted),
            chevron: true,
            onTap: _pickLanguage,
          ),
          const RDivider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              RSpace.gutter,
              RSpace.lg,
              RSpace.gutter,
              RSpace.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.narration, style: t.body),
                const SizedBox(height: RSpace.sm),
                RSegmented<String>(
                  value: _riwoya,
                  onChanged: _setRiwoya,
                  options: [
                    (value: 'hafs', label: tr.hafsNarration, icon: null),
                    (value: 'qaloun', label: tr.qaloonNarration, icon: null),
                  ],
                ),
              ],
            ),
          ),
          const RDivider(),
          _SizeSetting(
            label: S.verseSize,
            value: quranfontSize.clamp(22, 56).toDouble(),
            min: 22,
            max: 56,
            onChanged: _setVerseSize,
            onChangeEnd: (_) => _commitSizes(),
            preview: Text(
              'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: _riwoya == 'qaloun'
                    ? RFont.quranQaloun
                    : RFont.quranHafs,
                fontSize: quranfontSize,
                height: 1.9,
                color: p.ink,
              ),
            ),
          ),
          const RDivider(),
          _SizeSetting(
            label: S.surahNameSize,
            value: mytitlefontSize.clamp(24, 32).toDouble(),
            min: 24,
            max: 32,
            onChanged: _setTitleSize,
            onChangeEnd: (_) => _commitSizes(),
            preview: Text(
              tr.theQuran,
              textAlign: TextAlign.center,
              style: t.name.copyWith(
                fontSize: 21 * mytitlefontSize.clamp(24, 32) / 26,
              ),
            ),
          ),

          // ------------------------------------------------------- Support
          SectionLabel(tr.support),
          RRow(
            title: tr.contactDeveloper,
            icon: Icons.support_agent_rounded,
            chevron: true,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ContactDeveloperPage()),
            ),
          ),
        ],
      ),
    );
  }
}

class _SizeSetting extends StatelessWidget {
  const _SizeSetting({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.onChangeEnd,
    required this.preview,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        RSpace.gutter,
        RSpace.lg,
        RSpace.gutter,
        RSpace.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: t.body)),
              Text('${value.round()}', style: t.numeral),
            ],
          ),
          Container(
            margin: const EdgeInsets.only(top: RSpace.md),
            padding: const EdgeInsets.symmetric(
              horizontal: RSpace.lg,
              vertical: RSpace.md,
            ),
            constraints: const BoxConstraints(minHeight: 84),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.surfaceRaised,
              borderRadius: BorderRadius.circular(RRadius.md),
              border: Border.all(color: p.line),
            ),
            child: preview,
          ),
          Row(
            children: [
              Icon(Icons.text_fields_rounded, size: 16, color: p.inkMuted),
              Expanded(
                child: Slider(
                  value: value,
                  min: min,
                  max: max,
                  divisions: (max - min).round(),
                  label: '${value.round()}',
                  onChanged: onChanged,
                  onChangeEnd: onChangeEnd,
                ),
              ),
              Icon(Icons.text_fields_rounded, size: 24, color: p.inkMuted),
            ],
          ),
        ],
      ),
    );
  }
}
