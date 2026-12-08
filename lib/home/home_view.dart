import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/main.dart';
import 'package:risala/menu/menu.dart';
import 'package:risala/models/sura.dart';
import 'package:risala/my_views/quran/quran_view/quran_view.dart';
import 'package:risala/streak/streak.dart';
import 'package:risala/translation/translation.dart';
import 'package:risala/vars/texts.dart';

/// Strips diacritics and unifies letter forms so search is forgiving.
String normalizeArabic(String text) {
  if (text.isEmpty) return '';
  return text
      .replaceAll(RegExp(r'[ؐ-ًؚ-ٰٟۖ-ۭ]'), '')
      .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .trim();
}

/// Loosens Latin spellings so "rahman" finds "Ar-Rahmaan" and "fatiha"
/// finds "Al-Faatiha": letters only, doubled letters collapsed.
String normalizeLatin(String text) {
  final letters = text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  final out = StringBuffer();
  for (var i = 0; i < letters.length; i++) {
    if (i == 0 || letters[i] != letters[i - 1]) out.write(letters[i]);
  }
  return out.toString();
}

List<Map<String, dynamic>> _parseVerses(String jsonString) {
  final List<dynamic> data = json.decode(jsonString) as List<dynamic>;
  return [
    for (final item in data)
      if (item is Map)
        {
          'surah_number': item['surah_number'],
          'verse_number': item['verse_number'],
          'content': item['content'] ?? '',
          'search': normalizeArabic('${item['content'] ?? ''}'),
        },
  ];
}

/// The Quran tab: pick up where you left off, search, or browse the index.
class HomeView extends StatefulWidget {
  const HomeView({super.key, required this.streak, required this.settingsKey});

  final StreakController streak;
  final GlobalKey settingsKey;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  Timer? _debounce;

  List<Surah>? _surahs;
  Object? _loadError;

  // Verse search data is large, so it is parsed off the UI thread.
  List<Map<String, dynamic>>? _verses;
  bool _versesLoading = false;

  String _query = '';
  List<Surah> _surahHits = const [];
  List<Map<String, dynamic>> _verseHits = const [];
  int _verseHitCount = 0;

  static const int _maxVerseHits = 60;

  @override
  void initState() {
    super.initState();
    _loadSurahs();
    _searchFocus.addListener(() {
      if (_searchFocus.hasFocus) _ensureVerses();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _loadSurahs() async {
    setState(() => _loadError = null);
    try {
      final list = await loadSurahIndex();
      if (mounted) setState(() => _surahs = list);
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  Future<void> _ensureVerses() async {
    if (_verses != null || _versesLoading) return;
    _versesLoading = true;
    try {
      final riwoya = sharedPref.getString('riwoya') ?? 'hafs';
      final raw = await rootBundle.loadString(
        'assets/json/quran/quran_for_search_$riwoya.json',
      );
      final parsed = await compute(_parseVerses, raw);
      if (!mounted) return;
      _verses = parsed;
      _runSearch();
    } catch (e) {
      debugPrint('Verse search data failed to load: $e');
    } finally {
      _versesLoading = false;
      if (mounted) setState(() {});
    }
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      _query = value.trim();
      _runSearch();
    });
    // Reflect the clear button immediately.
    setState(() {});
  }

  void _runSearch() {
    final surahs = _surahs ?? const <Surah>[];
    final q = normalizeArabic(_query);
    final qLatin = normalizeLatin(_query);

    if (q.length < 2 && int.tryParse(q) == null) {
      setState(() {
        _surahHits = const [];
        _verseHits = const [];
        _verseHitCount = 0;
      });
      return;
    }

    final surahHits = surahs.where((s) {
      return normalizeArabic(s.name).contains(q) ||
          (qLatin.length >= 2 &&
              (normalizeLatin(s.englishName).contains(qLatin) ||
                  normalizeLatin(s.englishNameTranslation)
                      .contains(qLatin))) ||
          '${s.number}' == q;
    }).toList();

    final verseHits = <Map<String, dynamic>>[];
    var count = 0;
    final verses = _verses;
    if (verses != null) {
      for (final v in verses) {
        if ((v['search'] as String).contains(q)) {
          count++;
          if (verseHits.length < _maxVerseHits) verseHits.add(v);
        }
      }
    }

    setState(() {
      _surahHits = surahHits;
      _verseHits = verseHits;
      _verseHitCount = count;
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _search.clear();
    _query = '';
    _searchFocus.unfocus();
    _runSearch();
  }

  Future<void> _open(int surah, {int mode = 0, int? verse}) async {
    _searchFocus.unfocus();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuranView(
          surahNumber: surah,
          x: mode,
          searchedVerse: verse,
        ),
      ),
    );
    // The bookmark may have moved while reading.
    if (mounted) setState(() {});
  }

  void _openSettings() {
    _searchFocus.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const Menu()),
    );
  }

  bool get _searching =>
      _query.length >= 2 || int.tryParse(_query) != null;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return GroundScaffold(
      title: tr.theQuran,
      actions: [
        StreakChip(controller: widget.streak),
        const SizedBox(width: RSpace.xs),
        RIconButton(
          key: widget.settingsKey,
          icon: Icons.tune_rounded,
          tooltip: S.settings,
          onGround: true,
          onPressed: _openSettings,
        ),
      ],
      headerBottom: _SearchField(
        controller: _search,
        focusNode: _searchFocus,
        hint: tr.searchHintText,
        onChanged: _onQueryChanged,
        onClear: _clearSearch,
      ),
      body: AnimatedSwitcher(
        duration: RMotion.base,
        child: _loadError != null
            ? RStateView(
                key: const ValueKey('error'),
                icon: Icons.error_outline_rounded,
                title: S.loadFailed,
                actionLabel: tr.retry,
                onAction: _loadSurahs,
              )
            : _surahs == null
                ? const RSkeletonList(key: ValueKey('loading'))
                : _searching
                    ? _buildResults(p)
                    : _buildIndex(_surahs!),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Index
  // -------------------------------------------------------------------------

  Widget _buildIndex(List<Surah> surahs) {
    final layout = sharedPref.getInt('sizeOfTextBar') ?? 1;
    final bottom = tabBarInset(context) + RSpace.xl;
    final savedSurah = sharedPref.getInt('surahsaved');
    final savedAyah = sharedPref.getInt('ayasaved');
    final Surah? saved = savedSurah == null
        ? null
        : surahs.where((s) => s.number == savedSurah).firstOrNull;

    return CustomScrollView(
      key: const ValueKey('index'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              RSpace.lg,
              RSpace.lg,
              RSpace.lg,
              RSpace.sm,
            ),
            child: _ContinueCard(
              surah: saved,
              ayah: savedAyah,
              eid: sharedPref.getBool('isToDatEid') ?? false,
              onTap: () => saved != null
                  ? _open(saved.number, mode: 1)
                  : _open(1),
            ),
          ),
        ),
        if (layout == 1)
          SliverPadding(
            padding: EdgeInsets.only(bottom: bottom),
            sliver: SliverList.separated(
              itemCount: surahs.length,
              separatorBuilder: (_, __) => const RDivider(indent: 84),
              itemBuilder: (_, i) => _SurahRow(
                surah: surahs[i],
                bookmarked: surahs[i].number == savedSurah,
                onTap: () => _open(surahs[i].number),
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              RSpace.lg,
              RSpace.sm,
              RSpace.lg,
              bottom,
            ),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: layout == 3 ? 3 : 2,
                mainAxisSpacing: RSpace.md,
                crossAxisSpacing: RSpace.md,
                mainAxisExtent: layout == 3 ? 124 : 132,
              ),
              itemCount: surahs.length,
              itemBuilder: (_, i) => _SurahTile(
                surah: surahs[i],
                compact: layout == 3,
                bookmarked: surahs[i].number == savedSurah,
                onTap: () => _open(surahs[i].number),
              ),
            ),
          ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Search results
  // -------------------------------------------------------------------------

  Widget _buildResults(RisalaPalette p) {
    final surahs = _surahs!;
    final bottom = tabBarInset(context) + RSpace.xl;
    final waitingForVerses = _verses == null;

    if (_surahHits.isEmpty && _verseHits.isEmpty && !waitingForVerses) {
      // Centre the message in what is left above the keyboard.
      final keyboard = MediaQuery.viewInsetsOf(context).bottom;
      return Padding(
        key: const ValueKey('empty'),
        padding: EdgeInsets.only(
          bottom: keyboard > 0 ? keyboard : tabBarInset(context),
        ),
        child: RStateView(
          icon: Icons.search_off_rounded,
          title: S.noResults,
          body: S.noResultsHint,
        ),
      );
    }

    return ListView(
      key: const ValueKey('results'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
        bottom: bottom + MediaQuery.viewInsetsOf(context).bottom,
      ),
      children: [
        if (_surahHits.isNotEmpty) ...[
          SectionLabel(
            S.surahs,
            padding: const EdgeInsets.fromLTRB(
              RSpace.gutter,
              RSpace.xl,
              RSpace.gutter,
              RSpace.xs,
            ),
          ),
          for (final s in _surahHits)
            _SurahRow(
              surah: s,
              bookmarked: false,
              onTap: () => _open(s.number),
            ),
        ],
        if (waitingForVerses)
          const Padding(
            padding: EdgeInsets.all(RSpace.xxl),
            child: RLoader(),
          ),
        if (_verseHits.isNotEmpty) ...[
          SectionLabel(
            _verseHitCount > _verseHits.length
                ? '${S.verses}  ${_verseHits.length} / $_verseHitCount'
                : '${S.verses}  $_verseHitCount',
          ),
          for (final v in _verseHits)
            _VerseHit(
              verse: v,
              surah: surahs
                  .where((s) => s.number == v['surah_number'])
                  .firstOrNull,
              onTap: () => _open(
                v['surah_number'] as int,
                mode: 2,
                verse: v['verse_number'] as int,
              ),
            ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pieces
// ---------------------------------------------------------------------------

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(RRadius.md),
      borderSide: BorderSide(color: p.groundLine),
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => focusNode.unfocus(),
      cursorColor: p.onGround,
      style: context.type.body.copyWith(color: p.onGround),
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: context.type.body.copyWith(color: p.onGroundMuted),
        fillColor: p.groundFill,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: Icon(Icons.search_rounded, color: p.onGroundMuted),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                onPressed: onClear,
                tooltip: S.close,
                icon: Icon(Icons.close_rounded, color: p.onGround, size: 20),
              ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: p.onGround, width: 1.4),
        ),
      ),
    );
  }
}

/// The one emphasised block on the screen: resume from the saved verse.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({
    required this.surah,
    required this.ayah,
    required this.eid,
    required this.onTap,
  });

  final Surah? surah;
  final int? ayah;
  final bool eid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final hasBookmark = surah != null;
    return Material(
      color: p.highlight,
      borderRadius: BorderRadius.circular(RRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(RSpace.lg),
          child: Row(
            children: [
              OctagramBadge(
                size: 56,
                color: p.accent,
                fill: p.surface.withValues(alpha: p.isDark ? 0.35 : 0.6),
                child: Icon(
                  hasBookmark
                      ? Icons.bookmark_rounded
                      : Icons.auto_stories_rounded,
                  color: p.accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: RSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eid
                          ? S.eidGreeting
                          : (hasBookmark
                              ? S.continueReading
                              : S.startReading),
                      style: t.label.copyWith(color: p.accent),
                    ),
                    const SizedBox(height: RSpace.xxs),
                    Text(
                      hasBookmark
                          ? surahDisplayName(surah!)
                          : S.startReadingHint,
                      maxLines: hasBookmark ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: hasBookmark
                          ? t.title.copyWith(fontSize: 24, height: 1.35)
                          : t.bodyMuted,
                    ),
                    if (hasBookmark && ayah != null)
                      Text(S.ayah(ayah!), style: t.caption),
                  ],
                ),
              ),
              const SizedBox(width: RSpace.sm),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: p.primary,
                  shape: BoxShape.circle,
                ),
                // This icon mirrors itself in right-to-left layouts.
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: p.onPrimary,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// User-controlled scale for names in the index (the "title size" setting).
double _nameScale() => (mytitlefontSize.clamp(24, 32)) / 26;

class _SurahRow extends StatelessWidget {
  const _SurahRow({
    required this.surah,
    required this.bookmarked,
    required this.onTap,
  });

  final Surah surah;
  final bool bookmarked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final arabic = appLanguage == 'ar';
    final meccan = surah.revelationType == 'Meccan';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RSpace.gutter,
          vertical: RSpace.md,
        ),
        child: Row(
          children: [
            OctagramBadge(
              label: '${surah.number}',
              color: bookmarked ? p.accent : p.ornament,
              fill: bookmarked ? p.highlight : null,
              textColor: bookmarked ? p.accent : p.ink,
            ),
            const SizedBox(width: RSpace.xl),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surahDisplayName(surah),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.name.copyWith(
                      fontSize: (arabic ? 21 : 19) * _nameScale(),
                    ),
                  ),
                  Text(
                    arabic
                        ? S.ayahCount(surah.numberOfAyahs)
                        : surah.englishNameTranslation,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: RSpace.md),
            if (arabic)
              Text(meccan ? S.meccan : S.medinan, style: t.caption)
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    surah.name,
                    textDirection: TextDirection.rtl,
                    style: t.name.copyWith(fontSize: 18, color: p.accent),
                  ),
                  Text(S.ayahCount(surah.numberOfAyahs), style: t.caption),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _SurahTile extends StatelessWidget {
  const _SurahTile({
    required this.surah,
    required this.compact,
    required this.bookmarked,
    required this.onTap,
  });

  final Surah surah;
  final bool compact;
  final bool bookmarked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Material(
      color: bookmarked ? p.highlight : p.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RRadius.md),
        side: BorderSide(color: bookmarked ? p.accent : p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(RSpace.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OctagramBadge(
                label: '${surah.number}',
                size: compact ? 36 : 40,
                color: bookmarked ? p.accent : p.ornament,
              ),
              const SizedBox(height: RSpace.sm),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  surahDisplayName(surah),
                  maxLines: 1,
                  style: t.name.copyWith(
                    fontSize: (compact ? 16 : 19) * _nameScale(),
                  ),
                ),
              ),
              Text(
                S.ayahCount(surah.numberOfAyahs),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.caption.copyWith(fontSize: compact ? 11.5 : 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerseHit extends StatelessWidget {
  const _VerseHit({
    required this.verse,
    required this.surah,
    required this.onTap,
  });

  final Map<String, dynamic> verse;
  final Surah? surah;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RSpace.gutter,
          vertical: RSpace.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${surah == null ? '' : surahDisplayName(surah!)}  '
              '${S.ayah(verse['verse_number'] as int)}',
              style: t.label.copyWith(color: context.palette.accent),
            ),
            const SizedBox(height: RSpace.xs),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                '${verse['content']}',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.start,
                style: t.prose.copyWith(fontSize: 20, height: 1.9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
