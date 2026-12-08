import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:risala/main.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';

class BukhariChapterView extends StatefulWidget {
  const BukhariChapterView({
    super.key,
    required this.chapterId,
  });

  // ID الباب، وهو نفسه اسم ملف JSON.
  final int chapterId;

  @override
  State<BukhariChapterView> createState() => _BukhariChapterViewState();
}

class _BukhariChapterViewState extends State<BukhariChapterView> {
  static const String languagePreferenceKey = 'bukhariChapterLanguage';

  late final String selectedLanguage;
  late final Future<_ChapterData> chapterFuture;

  bool get isArabic => selectedLanguage == 'ar';

  @override
  void initState() {
    super.initState();

    // استعادة اللغة التي اختارها المستخدم سابقًا.
    final savedLanguage = sharedPref.getString(languagePreferenceKey);

    // استخدام لغة التطبيق كخيار احتياطي عند عدم وجود لغة محفوظة.
    final appLanguage = sharedPref.getString('selectedValue');

    selectedLanguage = savedLanguage == 'ar' || savedLanguage == 'en'
        ? savedLanguage!
        : appLanguage == 'en'
            ? 'en'
            : 'ar';

    // تحميل ملف الباب المطلوب مرة واحدة.
    chapterFuture = loadChapter();
  }

  // ==========================================
  // تحميل بيانات الباب من ملف JSON
  // ==========================================

  Future<_ChapterData> loadChapter() async {
    final filePath = 'assets/json/bukhari/${widget.chapterId}.json';

    final jsonString = await rootBundle.loadString(filePath);
    final dynamic decoded = jsonDecode(jsonString);

    if (decoded is! Map) {
      throw const FormatException(
        'تنسيق ملف الباب غير صحيح.',
      );
    }

    final data = Map<String, dynamic>.from(decoded);

    // بيانات الكتاب.
    final metadataRaw = data['metadata'];

    if (metadataRaw is! Map) {
      throw const FormatException(
        'لم يتم العثور على بيانات الكتاب.',
      );
    }

    final metadata = Map<String, dynamic>.from(metadataRaw);

    final languageMetadataRaw = metadata[isArabic ? 'arabic' : 'english'];

    if (languageMetadataRaw is! Map) {
      throw const FormatException(
        'لم يتم العثور على بيانات الكتاب باللغة المطلوبة.',
      );
    }

    final languageMetadata = Map<String, dynamic>.from(languageMetadataRaw);

    // بيانات الباب نفسه.
    final chapterRaw = data['chapter'];

    if (chapterRaw is! Map) {
      throw const FormatException(
        'لم يتم العثور على بيانات الباب.',
      );
    }

    final chapter = Map<String, dynamic>.from(chapterRaw);

    // قائمة الأحاديث.
    final hadithsRaw = data['hadiths'];

    if (hadithsRaw is! List) {
      throw const FormatException(
        'لم يتم العثور على قائمة الأحاديث.',
      );
    }

    final hadiths = hadithsRaw
        .whereType<Map>()
        .map(
          (item) => Map<String, dynamic>.from(item),
        )
        .toList();

    final rawTotal = data['total_hadiths_in_chapter'];

    final totalHadiths = rawTotal is int ? rawTotal : hadiths.length;

    return _ChapterData(
      chapterId: widget.chapterId,
      chapterTitle: chapter[isArabic ? 'arabic' : 'english']?.toString() ??
          (isArabic ? 'باب غير معروف' : 'Unknown chapter'),
      bookTitle: languageMetadata['title']?.toString() ??
          (isArabic ? 'صحيح البخاري' : 'Sahih al-Bukhari'),
      author: languageMetadata['author']?.toString() ??
          (isArabic
              ? 'الإمام محمد بن إسماعيل البخاري'
              : 'Imam Muhammad ibn Ismail al-Bukhari'),
      totalHadiths: totalHadiths,
      hadiths: hadiths,
    );
  }

  // ==========================================
  // الواجهة الرئيسية
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: FutureBuilder<_ChapterData>(
            future: chapterFuture,
            builder: (context, snapshot) => Text(
              snapshot.data?.chapterTitle ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        body: FutureBuilder<_ChapterData>(
          future: chapterFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const RLoader();
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return RStateView(
                icon: Icons.error_outline_rounded,
                title: S.loadFailed,
                body: isArabic
                    ? 'تعذّر فتح هذا الباب. ارجع وحاول مرة أخرى.'
                    : 'This chapter could not be opened. Go back and try again.',
                actionLabel: S.back,
                onAction: () => Navigator.of(context).maybePop(),
              );
            }

            final data = snapshot.data!;

            if (data.hadiths.isEmpty) {
              return RStateView(
                icon: Icons.history_edu_outlined,
                title: isArabic
                    ? 'لا توجد أحاديث في هذا الباب'
                    : 'This chapter has no hadiths',
              );
            }

            return ListView.separated(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + RSpace.xxxl,
              ),
              itemCount: data.hadiths.length + 1,
              separatorBuilder: (_, i) =>
                  i == 0 ? const SizedBox.shrink() : const RDivider(),
              itemBuilder: (context, index) {
                if (index == 0) return buildChapterHeader(data);
                return buildHadith(data.hadiths[index - 1], index - 1);
              },
            );
          },
        ),
      ),
    );
  }

  // ==========================================
  // رأس الصفحة: الكتاب والمؤلف وعدد الأحاديث
  // ==========================================

  Widget buildChapterHeader(_ChapterData data) {
    final p = context.palette;
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        RSpace.gutter,
        RSpace.sm,
        RSpace.gutter,
        RSpace.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.chapterTitle, style: t.display.copyWith(fontSize: 28)),
          const SizedBox(height: RSpace.sm),
          Text(data.bookTitle, style: t.label.copyWith(color: p.accent)),
          const SizedBox(height: RSpace.xxs),
          Text(data.author, style: t.caption),
          const SizedBox(height: RSpace.xxs),
          Text(
            isArabic
                ? 'عدد الأحاديث: ${data.totalHadiths}'
                : '${data.totalHadiths} hadiths',
            style: t.caption,
          ),
        ],
      ),
    );
  }

  // ==========================================
  // الحديث
  // ==========================================

  Widget buildHadith(Map<String, dynamic> hadith, int index) {
    final p = context.palette;
    final t = context.type;
    final hadithId = hadith['id']?.toString() ?? '${index + 1}';
    final String arabicText = hadith['arabic']?.toString() ?? '';

    final dynamic englishRaw = hadith['english'];
    final Map<String, dynamic> englishData = englishRaw is Map
        ? Map<String, dynamic>.from(englishRaw)
        : <String, dynamic>{};
    final String narrator = englishData['narrator']?.toString() ?? '';
    final String englishText = englishData['text']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        RSpace.gutter,
        RSpace.xl,
        RSpace.gutter,
        RSpace.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              OctagramBadge(label: hadithId, size: 38),
              const SizedBox(width: RSpace.md),
              Expanded(
                child: Text(
                  isArabic ? 'حديث $hadithId' : 'Hadith $hadithId',
                  style: t.label.copyWith(color: p.inkMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: RSpace.md),
          if (isArabic)
            SelectableText(
              arabicText.isNotEmpty
                  ? arabicText
                  : 'لا يتوفر النص العربي لهذا الحديث.',
              textDirection: TextDirection.rtl,
              style: t.prose,
            )
          else ...[
            if (narrator.isNotEmpty) ...[
              Text(
                narrator,
                style: t.body.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: RSpace.sm),
            ],
            SelectableText(
              englishText.isNotEmpty
                  ? englishText
                  : 'English text is not available for this hadith.',
              textDirection: TextDirection.ltr,
              style: t.body.copyWith(fontSize: 17, height: 1.7),
            ),
          ],
        ],
      ),
    );
  }
}

// ==========================================
// نموذج بيانات الباب
// ==========================================

class _ChapterData {
  final int chapterId;
  final String chapterTitle;
  final String bookTitle;
  final String author;
  final int totalHadiths;
  final List<Map<String, dynamic>> hadiths;

  const _ChapterData({
    required this.chapterId,
    required this.chapterTitle,
    required this.bookTitle,
    required this.author,
    required this.totalHadiths,
    required this.hadiths,
  });
}
