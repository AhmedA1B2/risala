import 'package:flutter_test/flutter_test.dart';
import 'package:risala/my_views/quran/quran_service/tafsir_ayah_alignment.dart';

void main() {
  group('Qalun-to-Hafs tafsir alignment', () {
    test('maps Qalun Al-Fatiha verse numbers to the corresponding Hafs text', () {
      final mapping = buildQalounToHafsAyahMap(
        hafsVerses: [
          {'verse_number': 1, 'content': 'بسم الله الرحمن الرحيم'},
          {'verse_number': 2, 'content': 'الحمد لله رب العالمين'},
          {'verse_number': 3, 'content': 'الرحمن الرحيم'},
          {'verse_number': 4, 'content': 'مالك يوم الدين'},
          {'verse_number': 5, 'content': 'إياك نعبد وإياك نستعين'},
          {'verse_number': 6, 'content': 'اهدنا الصراط المستقيم'},
          {'verse_number': 7, 'content': 'صراط الذين أنعمت عليهم غير المغضوب عليهم ولا الضالين'},
        ],
        qalounVerses: [
          {'verse_number': 1, 'content': 'اَلْحَمْدُ لِلهِ رَبِّ اَلْعَٰلَمِينَ'},
          {'verse_number': 2, 'content': 'اَلرَّحْمَٰنِ اَلرَّحِيمِ'},
          {'verse_number': 3, 'content': 'مَلِكِ يَوْمِ اَ۬لدِّينِ'},
          {'verse_number': 4, 'content': 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ'},
          {'verse_number': 5, 'content': 'اُ۪هْدِنَا اَلصِّرَٰطَ اَلْمُسْتَقِيمَ'},
          {'verse_number': 6, 'content': 'صِرَٰطَ اَلذِينَ أَنْعَمْتَ عَلَيْهِمْ'},
          {'verse_number': 7, 'content': 'غَيْرِ اَلْمَغْضُوبِ عَلَيْهِمْ وَلَا اَلضَّآلِّينَ'},
        ],
      );

      expect(mapping[1], [2]);
      expect(mapping[2], [3]);
      expect(mapping[3], [4]);
      expect(mapping[4], [5]);
      expect(mapping[5], [6]);
      expect(mapping[6], [7]);
      expect(mapping[7], [7]);
    });

    test('maps a Qalun verse containing two Hafs verses to both source ayahs', () {
      final mapping = buildQalounToHafsAyahMap(
        hafsVerses: [
          {'verse_number': 1, 'content': 'الم'},
          {'verse_number': 2, 'content': 'ذلك الكتاب لا ريب فيه هدى للمتقين'},
          {'verse_number': 3, 'content': 'الذين يؤمنون بالغيب ويقيمون الصلاة'},
        ],
        qalounVerses: [
          {'verse_number': 1, 'content': 'أَلَٓمِّٓۖ ذَٰلِكَ اَ۬لْكِتَٰبُ لَا رَيْبَۖ فِيهِ هُدىٗ لِّلْمُتَّقِينَ'},
          {'verse_number': 2, 'content': 'اَ۬لذِينَ يُؤْمِنُونَ بِالْغَيْبِ وَيُقِيمُونَ اَ۬لصَّلَوٰةَ'},
        ],
      );

      expect(mapping[1], [1, 2]);
      expect(mapping[2], [3]);
    });
  });
}
