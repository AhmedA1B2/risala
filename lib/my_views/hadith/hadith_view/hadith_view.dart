import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/main.dart';
import 'package:risala/menu/views/contact_developer_page.dart';
import 'package:risala/my_views/hadith/hadith_view/bukhari_chapter_view.dart';
import 'package:risala/translation/translation.dart';

/// The Hadith tab: the chapters of Sahih al-Bukhari, in Arabic or English.
class HadithView extends StatefulWidget {
  const HadithView({super.key});

  @override
  State<HadithView> createState() => _HadithViewState();
}

class _HadithViewState extends State<HadithView> {
  static const String _languageKey = 'bukhariChapterLanguage';
  static const String _chapterNamesPath =
      'assets/json/bukhari/names_of_chapters/chapter_names.json';

  late String _language;
  late bool _showUnsupportedNote;
  late Future<_ChapterListData> _chapters = _load();

  @override
  void initState() {
    super.initState();
    final saved = sharedPref.getString(_languageKey);
    final hasSaved = saved == 'ar' || saved == 'en';
    _language = hasSaved ? saved! : (appLanguage == 'ar' ? 'ar' : 'en');

    // The book exists in two languages. Readers of any other language get a
    // short note instead of a blocking dialog, and English to start with.
    _showUnsupportedNote =
        !hasSaved && appLanguage != 'ar' && appLanguage != 'en';
  }

  Future<_ChapterListData> _load() async {
    final decoded = jsonDecode(await rootBundle.loadString(_chapterNamesPath));
    if (decoded is! List) {
      throw const FormatException('chapter_names.json must contain a list.');
    }
    final chapters = decoded
        .whereType<Map>()
        .map((m) => _ChapterInfo.fromMap(Map<String, dynamic>.from(m)))
        .toList();

    String arabicTitle = 'صحيح البخاري';
    String englishTitle = 'Sahih al-Bukhari';
    try {
      final meta = jsonDecode(
        await rootBundle.loadString('assets/json/bukhari/1.json'),
      );
      final metadata = meta is Map ? meta['metadata'] : null;
      if (metadata is Map) {
        arabicTitle = metadata['arabic']?['title']?.toString() ?? arabicTitle;
        englishTitle =
            metadata['english']?['title']?.toString() ?? englishTitle;
      }
    } catch (_) {
      // The titles above are good defaults.
    }

    return _ChapterListData(
      chapters: chapters,
      arabicBookTitle: arabicTitle,
      englishBookTitle: englishTitle,
    );
  }

  Future<void> _setLanguage(String language) async {
    if (language == _language) return;
    setState(() {
      _language = language;
      _showUnsupportedNote = false;
    });
    await sharedPref.setString(_languageKey, language);
  }

  Future<void> _dismissNote() async {
    setState(() => _showUnsupportedNote = false);
    await sharedPref.setString(_languageKey, _language);
  }

  void _openChapter(_ChapterInfo chapter) {
    // The chapter view reads the saved language.
    sharedPref.setString(_languageKey, _language);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BukhariChapterView(chapterId: chapter.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = _language == 'ar';

    return GroundScaffold(
      title: S.tabHadith,
      headerBottom: RSegmented<String>(
        onGround: true,
        value: _language,
        onChanged: _setLanguage,
        options: const [
          (value: 'ar', label: 'العربية', icon: null),
          (value: 'en', label: 'English', icon: null),
        ],
      ),
      body: FutureBuilder<_ChapterListData>(
        future: _chapters,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const RSkeletonList();
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return RStateView(
              icon: Icons.error_outline_rounded,
              title: S.loadFailed,
              actionLabel: tr.retry,
              onAction: () => setState(() => _chapters = _load()),
            );
          }

          final data = snapshot.data!;
          final p = context.palette;
          final t = context.type;

          return CustomScrollView(
            slivers: [
              if (_showUnsupportedNote)
                SliverToBoxAdapter(
                  child: _UnsupportedNote(
                    message: tr.hadithLangMessage,
                    contactLabel: tr.contactDeveloper,
                    onContact: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ContactDeveloperPage(),
                      ),
                    ),
                    onDismiss: _dismissNote,
                  ),
                ),
              SliverToBoxAdapter(
                child: Directionality(
                  textDirection:
                      isArabic ? TextDirection.rtl : TextDirection.ltr,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      RSpace.gutter,
                      RSpace.xl,
                      RSpace.gutter,
                      RSpace.sm,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            isArabic
                                ? data.arabicBookTitle
                                : data.englishBookTitle,
                            style: t.title,
                          ),
                        ),
                        Text(
                          '${data.chapters.length} ${S.chapters}',
                          style: t.caption,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding:
                    EdgeInsets.only(bottom: tabBarInset(context) + RSpace.xl),
                sliver: SliverList.separated(
                  itemCount: data.chapters.length,
                  separatorBuilder: (_, __) => const RDivider(indent: 84),
                  itemBuilder: (_, i) {
                    final chapter = data.chapters[i];
                    return Directionality(
                      textDirection:
                          isArabic ? TextDirection.rtl : TextDirection.ltr,
                      child: InkWell(
                        onTap: () => _openChapter(chapter),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: RSpace.gutter,
                            vertical: RSpace.md,
                          ),
                          child: Row(
                            children: [
                              OctagramBadge(
                                label: '${chapter.id}',
                                color: p.ornament,
                              ),
                              const SizedBox(width: RSpace.xl),
                              Expanded(
                                child: Text(
                                  isArabic ? chapter.arabic : chapter.english,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: isArabic
                                      ? t.name
                                      : t.body.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _UnsupportedNote extends StatelessWidget {
  const _UnsupportedNote({
    required this.message,
    required this.contactLabel,
    required this.onContact,
    required this.onDismiss,
  });

  final String message;
  final String contactLabel;
  final VoidCallback onContact;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        RSpace.lg,
        RSpace.lg,
        RSpace.lg,
        0,
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(
        RSpace.lg,
        RSpace.md,
        RSpace.xs,
        RSpace.xs,
      ),
      decoration: BoxDecoration(
        color: p.highlight,
        borderRadius: BorderRadius.circular(RRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: RSpace.sm),
                  child: Text(
                    message,
                    style: context.type.body.copyWith(fontSize: 15),
                  ),
                ),
              ),
              RIconButton(
                icon: Icons.close_rounded,
                tooltip: S.close,
                onPressed: onDismiss,
              ),
            ],
          ),
          TextButton(onPressed: onContact, child: Text(contactLabel)),
        ],
      ),
    );
  }
}

class _ChapterInfo {
  final int id;
  final String arabic;
  final String english;

  const _ChapterInfo({
    required this.id,
    required this.arabic,
    required this.english,
  });

  factory _ChapterInfo.fromMap(Map<String, dynamic> map) {
    final rawId = map['id'];
    final int? id =
        rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    if (id == null) {
      throw const FormatException('A chapter has no valid id.');
    }
    return _ChapterInfo(
      id: id,
      arabic: map['arabic']?.toString() ?? '',
      english: map['english']?.toString() ?? '',
    );
  }
}

class _ChapterListData {
  final List<_ChapterInfo> chapters;
  final String arabicBookTitle;
  final String englishBookTitle;

  const _ChapterListData({
    required this.chapters,
    required this.arabicBookTitle,
    required this.englishBookTitle,
  });
}
