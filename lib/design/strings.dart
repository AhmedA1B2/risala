import 'package:risala/translation/translation.dart';

/// Interface strings introduced with the redesigned UI.
///
/// Longer, pre-existing copy still comes from `the_translation.json` (see
/// [tr]). Each entry lists the nine shipped languages in this order:
/// ar, en, sp, it, in, cn, bn, ru, jp.
abstract final class S {
  static const List<String> _order = [
    'ar', 'en', 'sp', 'it', 'in', 'cn', 'bn', 'ru', 'jp' //
  ];

  static String _t(String key) {
    final row = _table[key];
    if (row == null) return key;
    final i = _order.indexOf(appLanguage);
    return row[i < 0 ? 1 : i];
  }

  static String _f(String key, Map<String, Object> args) {
    var s = _t(key);
    args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }

  // Navigation
  static String get appName => _t('appName');
  static String get tabQuran => _t('tabQuran');
  static String get tabHadith => _t('tabHadith');
  static String get tabQibla => _t('tabQibla');
  static String get tabTasbih => _t('tabTasbih');
  static String get tabReminders => _t('tabReminders');
  static String get settings => _t('settings');
  static String get close => _t('close');
  static String get cancel => _t('cancel');
  static String get back => _t('back');
  static String get loadFailed => _t('loadFailed');

  // Quran index
  static String get continueReading => _t('continueReading');
  static String get startReading => _t('startReading');
  static String get startReadingHint => _t('startReadingHint');
  static String get meccan => _t('meccan');
  static String get medinan => _t('medinan');
  static String get noResults => _t('noResults');
  static String get noResultsHint => _t('noResultsHint');
  static String get surahs => _t('surahs');
  static String get verses => _t('verses');
  static String ayah(int n) => _f('ayah', {'n': n});
  static String ayahCount(int n) {
    if (appLanguage == 'ar') {
      return (n >= 3 && n <= 10) ? '$n آيات' : '$n آية';
    }
    return _f('ayahCount', {'n': n});
  }

  // Reader
  static String get listen => _t('listen');
  static String get stop => _t('stop');
  static String get pause => _t('pause');
  static String get resume => _t('resume');
  static String get bookmark => _t('bookmark');
  static String get tafsir => _t('tafsir');
  static String get copy => _t('copy');
  static String get word => _t('word');
  static String get reciter => _t('reciter');
  static String get download => _t('download');
  static String get downloaded => _t('downloaded');
  static String get downloadFailed => _t('downloadFailed');
  static String get nextSurah => _t('nextSurah');
  static String get previousSurah => _t('previousSurah');
  static String get tapVerseHint => _t('tapVerseHint');
  static String get noTafsir => _t('noTafsir');
  static String get noInternet => _t('noInternet');
  static String get audioFailed => _t('audioFailed');
  static String get loadingAudio => _t('loadingAudio');
  static String get listenToSurah => _t('listenToSurah');

  // Hadith
  static String hadithNumber(Object n) => _f('hadithNumber', {'n': n});
  static String hadithCount(int n) => _f('hadithCount', {'n': n});
  static String get chapters => _t('chapters');

  // Qibla
  static String get facingQibla => _t('facingQibla');
  static String get turnToQibla => _t('turnToQibla');
  static String get fromNorth => _t('fromNorth');
  static String get refreshLocation => _t('refreshLocation');

  // Tasbih
  static String get tapToCount => _t('tapToCount');
  static String get reset => _t('reset');
  static String get changeDhikr => _t('changeDhikr');
  static String get chooseCategory => _t('chooseCategory');
  static String get emptyCategory => _t('emptyCategory');
  static String rounds(int n) => _f('rounds', {'n': n});

  // Reminders
  static String get remindersEmptyTitle => _t('remindersEmptyTitle');
  static String get remindersEmptyBody => _t('remindersEmptyBody');
  static String get newReminder => _t('newReminder');
  static String get reminderTitle => _t('reminderTitle');
  static String get reminderMessage => _t('reminderMessage');
  static String get repeatOn => _t('repeatOn');
  static String get everyDay => _t('everyDay');
  static String get saveReminder => _t('saveReminder');
  static String get delete => _t('delete');
  static String get deleteAll => _t('deleteAll');
  static String get deleteAllQuestion => _t('deleteAllQuestion');
  static String get cannotUndo => _t('cannotUndo');
  static String get titleRequired => _t('titleRequired');
  static String get timeRequired => _t('timeRequired');
  static String get dayRequired => _t('dayRequired');
  static String get reminderSaved => _t('reminderSaved');
  static String get reminderDeleted => _t('reminderDeleted');
  static String get notificationsOff => _t('notificationsOff');
  static String get enable => _t('enable');

  // Settings
  static String get language => _t('language');
  static String get narration => _t('narration');
  static String get surahNameSize => _t('surahNameSize');
  static String get verseSize => _t('verseSize');
  static String get surahLayout => _t('surahLayout');
  static String get layoutList => _t('layoutList');
  static String get layoutGrid => _t('layoutGrid');
  static String get layoutCompact => _t('layoutCompact');
  static String get translucentBar => _t('translucentBar');
  static String get translucentBarHint => _t('translucentBarHint');
  static String get reading => _t('reading');
  static String get settingsSaved => _t('settingsSaved');

  // Onboarding and guidance
  static String get welcomeTitle => _t('welcomeTitle');
  static String get welcomeBody => _t('welcomeBody');
  static String get changeLater => _t('changeLater');
  static String get start => _t('start');
  static String get skip => _t('skip');
  static String get next => _t('next');
  static String get done => _t('done');
  static String stepOf(int a, int b) => _f('stepOf', {'a': a, 'b': b});
  static String get continueLabel => _t('continueLabel');

  // Streak
  static String get todayGoal => _t('todayGoal');
  static String get goalDone => _t('goalDone');
  static String minutesOf(int a, int b) => _f('minutesOf', {'a': a, 'b': b});
  static String get eidGreeting => _t('eidGreeting');

  /// 12-hour clock with a localised day period.
  static String time(int hour, int minute) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final mm = minute.toString().padLeft(2, '0');
    final am = hour < 12;
    final period = appLanguage == 'ar' ? (am ? 'ص' : 'م') : (am ? 'AM' : 'PM');
    return '$h:$mm $period';
  }

  static const Map<String, List<String>> _table = {
    'appName': ['رسالة', 'Risala', 'Risala', 'Risala', 'Risala', 'Risala', 'রিসালা', 'Рисаля', 'リサーラ'],
    'tabQuran': ['القرآن', 'Quran', 'Corán', 'Corano', "Al-Qur'an", '古兰经', 'কুরআন', 'Коран', 'クルアーン'],
    'tabHadith': ['الحديث', 'Hadith', 'Hadiz', 'Hadith', 'Hadis', '圣训', 'হাদিস', 'Хадисы', 'ハディース'],
    'tabQibla': ['القبلة', 'Qibla', 'Alquibla', 'Qibla', 'Kiblat', '朝向', 'কিবলা', 'Кибла', 'キブラ'],
    'tabTasbih': ['التسبيح', 'Tasbih', 'Tasbih', 'Tasbih', 'Tasbih', '赞念', 'তাসবিহ', 'Тасбих', 'タスビーフ'],
    'tabReminders': ['التذكيرات', 'Reminders', 'Avisos', 'Promemoria', 'Pengingat', '提醒', 'রিমাইন্ডার', 'Напоминания', 'リマインダー'],
    'settings': ['الإعدادات', 'Settings', 'Ajustes', 'Impostazioni', 'Pengaturan', '设置', 'সেটিংস', 'Настройки', '設定'],
    'close': ['إغلاق', 'Close', 'Cerrar', 'Chiudi', 'Tutup', '关闭', 'বন্ধ করুন', 'Закрыть', '閉じる'],
    'cancel': ['إلغاء', 'Cancel', 'Cancelar', 'Annulla', 'Batal', '取消', 'বাতিল', 'Отмена', 'キャンセル'],
    'back': ['رجوع', 'Back', 'Atrás', 'Indietro', 'Kembali', '返回', 'পেছনে', 'Назад', '戻る'],
    'loadFailed': ['تعذّر التحميل', "Couldn't load this", 'No se pudo cargar', 'Caricamento non riuscito', 'Gagal memuat', '无法加载', 'লোড করা যায়নি', 'Не удалось загрузить', '読み込めませんでした'],
    'continueReading': ['تابع القراءة', 'Continue reading', 'Seguir leyendo', 'Continua a leggere', 'Lanjutkan membaca', '继续阅读', 'পড়া চালিয়ে যান', 'Продолжить чтение', '続きを読む'],
    'startReading': ['ابدأ القراءة', 'Start reading', 'Empieza a leer', 'Inizia a leggere', 'Mulai membaca', '开始阅读', 'পড়া শুরু করুন', 'Начать чтение', '読み始める'],
    'startReadingHint': ['احفظ آية لتعود إليها من هنا', 'Bookmark a verse and pick up from here', 'Guarda una aleya y retómala aquí', 'Salva un versetto e riprendi da qui', 'Simpan ayat untuk melanjutkan dari sini', '收藏一节经文，即可从这里继续', 'একটি আয়াত সংরক্ষণ করুন, এখান থেকে আবার শুরু করুন', 'Сохраните аят и продолжайте отсюда', '節を保存すると、ここから再開できます'],
    'meccan': ['مكية', 'Meccan', 'Mequí', 'Meccana', 'Makkiyah', '麦加章', 'মাক্কী', 'Мекканская', 'マッカ啓示'],
    'medinan': ['مدنية', 'Medinan', 'Mediní', 'Medinese', 'Madaniyah', '麦地那章', 'মাদানী', 'Мединская', 'マディーナ啓示'],
    'noResults': ['لا توجد نتائج', 'No results', 'Sin resultados', 'Nessun risultato', 'Tidak ada hasil', '没有结果', 'কোনো ফলাফল নেই', 'Ничего не найдено', '結果がありません'],
    'noResultsHint': ['جرّب كلمة أخرى أو اسم سورة', 'Try another word or a surah name', 'Prueba otra palabra o el nombre de una sura', 'Prova un’altra parola o il nome di una sura', 'Coba kata lain atau nama surah', '换一个词或章名试试', 'অন্য শব্দ বা সূরার নাম লিখে দেখুন', 'Попробуйте другое слово или название суры', '別の語句か章名でお試しください'],
    'surahs': ['السور', 'Surahs', 'Suras', 'Sure', 'Surah', '章', 'সূরা', 'Суры', '章'],
    'verses': ['الآيات', 'Verses', 'Aleyas', 'Versetti', 'Ayat', '经文', 'আয়াত', 'Аяты', '節'],
    'ayah': ['الآية {n}', 'Verse {n}', 'Aleya {n}', 'Versetto {n}', 'Ayat {n}', '第 {n} 节', 'আয়াত {n}', 'Аят {n}', '第{n}節'],
    'ayahCount': ['{n} آية', '{n} verses', '{n} aleyas', '{n} versetti', '{n} ayat', '{n} 节', '{n} আয়াত', '{n} аятов', '{n}節'],
    'listen': ['استماع', 'Listen', 'Escuchar', 'Ascolta', 'Dengarkan', '聆听', 'শুনুন', 'Слушать', '聴く'],
    'stop': ['إيقاف', 'Stop', 'Detener', 'Ferma', 'Hentikan', '停止', 'থামান', 'Стоп', '停止'],
    'pause': ['إيقاف مؤقت', 'Pause', 'Pausar', 'Pausa', 'Jeda', '暂停', 'বিরতি', 'Пауза', '一時停止'],
    'resume': ['متابعة', 'Resume', 'Reanudar', 'Riprendi', 'Lanjutkan', '继续', 'আবার চালু', 'Продолжить', '再開'],
    'bookmark': ['حفظ', 'Bookmark', 'Guardar', 'Salva', 'Simpan', '收藏', 'সংরক্ষণ', 'Закладка', '保存'],
    'tafsir': ['التفسير', 'Tafsir', 'Tafsir', 'Tafsir', 'Tafsir', '注释', 'তাফসির', 'Тафсир', 'タフスィール'],
    'copy': ['نسخ', 'Copy', 'Copiar', 'Copia', 'Salin', '复制', 'কপি', 'Копировать', 'コピー'],
    'word': ['الكلمة', 'Word', 'Palabra', 'Parola', 'Kata', '单词', 'শব্দ', 'Слово', '単語'],
    'reciter': ['القارئ', 'Reciter', 'Recitador', 'Recitatore', 'Qari', '诵读者', 'ক্বারী', 'Чтец', '朗誦者'],
    'download': ['تنزيل', 'Download', 'Descargar', 'Scarica', 'Unduh', '下载', 'ডাউনলোড', 'Скачать', 'ダウンロード'],
    'downloaded': ['تم تنزيل السورة', 'Surah downloaded', 'Sura descargada', 'Sura scaricata', 'Surah diunduh', '本章已下载', 'সূরা ডাউনলোড হয়েছে', 'Сура скачана', '章をダウンロードしました'],
    'downloadFailed': ['تعذّر تنزيل السورة. تحقق من الاتصال وحاول مجددًا.', "Couldn't download the surah. Check your connection and try again.", 'No se pudo descargar la sura. Revisa la conexión e inténtalo de nuevo.', 'Impossibile scaricare la sura. Controlla la connessione e riprova.', 'Surah gagal diunduh. Periksa koneksi lalu coba lagi.', '无法下载本章，请检查网络后重试。', 'সূরা ডাউনলোড করা যায়নি। সংযোগ দেখে আবার চেষ্টা করুন।', 'Не удалось скачать суру. Проверьте соединение и повторите.', '章をダウンロードできませんでした。接続を確認して再試行してください。'],
    'nextSurah': ['السورة التالية', 'Next surah', 'Sura siguiente', 'Sura successiva', 'Surah berikutnya', '下一章', 'পরের সূরা', 'Следующая сура', '次の章'],
    'previousSurah': ['السورة السابقة', 'Previous surah', 'Sura anterior', 'Sura precedente', 'Surah sebelumnya', '上一章', 'আগের সূরা', 'Предыдущая сура', '前の章'],
    'tapVerseHint': ['اضغط على أي آية لسماعها أو قراءة تفسيرها أو حفظها', 'Tap any verse to listen, read its tafsir or bookmark it', 'Toca una aleya para escucharla, leer su tafsir o guardarla', 'Tocca un versetto per ascoltarlo, leggerne il tafsir o salvarlo', 'Ketuk ayat untuk mendengar, membaca tafsir, atau menyimpannya', '轻点任意经文即可聆听、阅读注释或收藏', 'শুনতে, তাফসির পড়তে বা সংরক্ষণ করতে যেকোনো আয়াতে চাপুন', 'Нажмите на аят, чтобы послушать, прочитать тафсир или сохранить', '節をタップすると、聴く・タフスィールを読む・保存ができます'],
    'noTafsir': ['لا يوجد تفسير لهذه الآية', 'No tafsir is available for this verse', 'No hay tafsir para esta aleya', 'Nessun tafsir per questo versetto', 'Tafsir ayat ini belum tersedia', '此节暂无注释', 'এই আয়াতের তাফসির নেই', 'Для этого аята нет тафсира', 'この節のタフスィールはありません'],
    'noInternet': ['لا يوجد اتصال بالإنترنت', 'No internet connection', 'Sin conexión a internet', 'Nessuna connessione a internet', 'Tidak ada koneksi internet', '没有网络连接', 'ইন্টারনেট সংযোগ নেই', 'Нет подключения к интернету', 'インターネットに接続されていません'],
    'audioFailed': ['تعذّر تشغيل الصوت. الاتصال بطيء، حاول مرة أخرى.', "Couldn't play the audio. The connection is slow — try again.", 'No se pudo reproducir el audio. La conexión es lenta; inténtalo de nuevo.', 'Impossibile riprodurre l’audio. Connessione lenta, riprova.', 'Audio gagal diputar. Koneksi lambat, coba lagi.', '无法播放音频，网络较慢，请重试。', 'অডিও চালানো যায়নি। সংযোগ ধীর, আবার চেষ্টা করুন।', 'Не удалось воспроизвести аудио. Медленное соединение — повторите.', '音声を再生できませんでした。接続が遅いようです。再試行してください。'],
    'loadingAudio': ['جارٍ التحميل…', 'Loading…', 'Cargando…', 'Caricamento…', 'Memuat…', '加载中…', 'লোড হচ্ছে…', 'Загрузка…', '読み込み中…'],
    'listenToSurah': ['استمع للسورة', 'Listen to the surah', 'Escuchar la sura', 'Ascolta la sura', 'Dengarkan surah', '聆听本章', 'সূরা শুনুন', 'Слушать суру', '章を聴く'],
    'hadithNumber': ['حديث {n}', 'Hadith {n}', 'Hadiz {n}', 'Hadith {n}', 'Hadis {n}', '圣训 {n}', 'হাদিস {n}', 'Хадис {n}', 'ハディース {n}'],
    'hadithCount': ['{n} حديثًا', '{n} hadiths', '{n} hadices', '{n} hadith', '{n} hadis', '{n} 段圣训', '{n}টি হাদিস', 'Хадисов: {n}', '{n}件のハディース'],
    'chapters': ['الأبواب', 'Chapters', 'Capítulos', 'Capitoli', 'Bab', '章节', 'অধ্যায়', 'Главы', '章'],
    'facingQibla': ['أنت باتجاه القبلة', 'You are facing the Qibla', 'Estás orientado a la alquibla', 'Sei rivolto verso la Qibla', 'Anda menghadap kiblat', '您正朝向天房', 'আপনি কিবলামুখী', 'Вы смотрите в сторону Киблы', 'キブラの方向を向いています'],
    'turnToQibla': ['أدر الهاتف حتى تصير الكعبة في الأعلى', 'Turn until the Kaaba sits at the top', 'Gira hasta que la Kaaba quede arriba', 'Ruota finché la Kaaba è in alto', 'Putar hingga Ka’bah berada di atas', '转动手机，直到天房位于顶部', 'কাবা উপরে না আসা পর্যন্ত ঘোরান', 'Поворачивайтесь, пока Кааба не окажется вверху', 'カアバが上に来るまで回してください'],
    'fromNorth': ['من الشمال', 'from north', 'desde el norte', 'da nord', 'dari utara', '（自正北）', 'উত্তর থেকে', 'от севера', '北から'],
    'refreshLocation': ['تحديث الموقع', 'Update location', 'Actualizar ubicación', 'Aggiorna posizione', 'Perbarui lokasi', '更新位置', 'অবস্থান হালনাগাদ', 'Обновить местоположение', '現在地を更新'],
    'tapToCount': ['اضغط في أي مكان للتسبيح', 'Tap anywhere to count', 'Toca en cualquier lugar para contar', 'Tocca ovunque per contare', 'Ketuk di mana saja untuk menghitung', '轻点任意位置计数', 'গুনতে যেকোনো জায়গায় চাপুন', 'Нажмите в любом месте для счёта', 'どこでもタップして数えます'],
    'reset': ['تصفير', 'Reset', 'Reiniciar', 'Azzera', 'Atur ulang', '归零', 'রিসেট', 'Сбросить', 'リセット'],
    'changeDhikr': ['تغيير الذكر', 'Change dhikr', 'Cambiar dhikr', 'Cambia dhikr', 'Ganti zikir', '更换赞词', 'যিকির বদলান', 'Сменить зикр', 'ズィクルを変更'],
    'chooseCategory': ['اختر قسمًا', 'Choose a category', 'Elige una categoría', 'Scegli una categoria', 'Pilih kategori', '选择分类', 'একটি বিভাগ বেছে নিন', 'Выберите раздел', 'カテゴリを選択'],
    'emptyCategory': ['لا توجد أذكار في هذا القسم', 'This category has no adhkar yet', 'Esta categoría aún no tiene adhkar', 'Questa categoria non ha ancora adhkar', 'Kategori ini belum memiliki zikir', '此分类暂无内容', 'এই বিভাগে এখনো কোনো যিকির নেই', 'В этом разделе пока нет азкаров', 'このカテゴリにはまだありません'],
    'rounds': ['{n} × 33', '{n} × 33', '{n} × 33', '{n} × 33', '{n} × 33', '{n} × 33', '{n} × 33', '{n} × 33', '{n} × 33'],
    'remindersEmptyTitle': ['لا توجد تذكيرات بعد', 'No reminders yet', 'Aún no hay avisos', 'Ancora nessun promemoria', 'Belum ada pengingat', '还没有提醒', 'এখনো কোনো রিমাইন্ডার নেই', 'Напоминаний пока нет', 'リマインダーはまだありません'],
    'remindersEmptyBody': ['أضف تذكيرًا لوِردك أو أذكارك في الوقت الذي يناسبك.', 'Set a reminder for your daily reading or adhkar at a time that suits you.', 'Crea un aviso para tu lectura diaria o tus adhkar a la hora que prefieras.', 'Imposta un promemoria per la lettura quotidiana o gli adhkar all’ora che preferisci.', 'Buat pengingat untuk bacaan harian atau zikir pada waktu yang Anda pilih.', '为每日诵读或赞念设置一个合适的提醒时间。', 'আপনার দৈনিক তিলাওয়াত বা যিকিরের জন্য সুবিধামতো সময়ে রিমাইন্ডার দিন।', 'Создайте напоминание о ежедневном чтении или азкарах в удобное время.', '毎日の読誦やズィクルのために、都合のよい時刻にリマインダーを設定しましょう。'],
    'newReminder': ['تذكير جديد', 'New reminder', 'Nuevo aviso', 'Nuovo promemoria', 'Pengingat baru', '新建提醒', 'নতুন রিমাইন্ডার', 'Новое напоминание', '新しいリマインダー'],
    'reminderTitle': ['العنوان', 'Title', 'Título', 'Titolo', 'Judul', '标题', 'শিরোনাম', 'Заголовок', 'タイトル'],
    'reminderMessage': ['النص (اختياري)', 'Message (optional)', 'Mensaje (opcional)', 'Messaggio (facoltativo)', 'Pesan (opsional)', '内容（可选）', 'বার্তা (ঐচ্ছিক)', 'Текст (необязательно)', 'メッセージ（任意）'],
    'repeatOn': ['التكرار', 'Repeat on', 'Repetir', 'Ripeti', 'Ulangi pada', '重复', 'পুনরাবৃত্তি', 'Повторять', '繰り返し'],
    'everyDay': ['كل يوم', 'Every day', 'Todos los días', 'Ogni giorno', 'Setiap hari', '每天', 'প্রতিদিন', 'Каждый день', '毎日'],
    'saveReminder': ['حفظ التذكير', 'Save reminder', 'Guardar aviso', 'Salva promemoria', 'Simpan pengingat', '保存提醒', 'রিমাইন্ডার সংরক্ষণ', 'Сохранить напоминание', 'リマインダーを保存'],
    'delete': ['حذف', 'Delete', 'Eliminar', 'Elimina', 'Hapus', '删除', 'মুছুন', 'Удалить', '削除'],
    'deleteAll': ['حذف الكل', 'Delete all', 'Eliminar todo', 'Elimina tutto', 'Hapus semua', '全部删除', 'সব মুছুন', 'Удалить все', 'すべて削除'],
    'deleteAllQuestion': ['حذف كل التذكيرات؟', 'Delete all reminders?', '¿Eliminar todos los avisos?', 'Eliminare tutti i promemoria?', 'Hapus semua pengingat?', '删除所有提醒？', 'সব রিমাইন্ডার মুছবেন?', 'Удалить все напоминания?', 'すべてのリマインダーを削除しますか？'],
    'cannotUndo': ['لا يمكن التراجع عن الحذف.', "This can't be undone.", 'Esta acción no se puede deshacer.', 'Questa azione non può essere annullata.', 'Tindakan ini tidak dapat dibatalkan.', '此操作无法撤销。', 'এটি আর ফেরানো যাবে না।', 'Это действие нельзя отменить.', 'この操作は取り消せません。'],
    'titleRequired': ['اكتب عنوانًا للتذكير', 'Give the reminder a title', 'Escribe un título para el aviso', 'Scrivi un titolo per il promemoria', 'Beri judul pengingat', '请填写提醒标题', 'রিমাইন্ডারের একটি শিরোনাম লিখুন', 'Введите заголовок напоминания', 'リマインダーのタイトルを入力してください'],
    'timeRequired': ['اختر وقت التذكير', 'Choose a time', 'Elige una hora', 'Scegli un orario', 'Pilih waktu', '请选择时间', 'একটি সময় বেছে নিন', 'Выберите время', '時刻を選択してください'],
    'dayRequired': ['اختر يومًا واحدًا على الأقل', 'Choose at least one day', 'Elige al menos un día', 'Scegli almeno un giorno', 'Pilih setidaknya satu hari', '请至少选择一天', 'অন্তত একটি দিন বেছে নিন', 'Выберите хотя бы один день', '少なくとも1日を選択してください'],
    'reminderSaved': ['تم حفظ التذكير', 'Reminder saved', 'Aviso guardado', 'Promemoria salvato', 'Pengingat disimpan', '提醒已保存', 'রিমাইন্ডার সংরক্ষিত হয়েছে', 'Напоминание сохранено', 'リマインダーを保存しました'],
    'reminderDeleted': ['تم حذف التذكير', 'Reminder deleted', 'Aviso eliminado', 'Promemoria eliminato', 'Pengingat dihapus', '提醒已删除', 'রিমাইন্ডার মুছে ফেলা হয়েছে', 'Напоминание удалено', 'リマインダーを削除しました'],
    'notificationsOff': ['الإشعارات متوقفة، فلن تصلك التذكيرات.', 'Notifications are off, so reminders won’t reach you.', 'Las notificaciones están desactivadas; no recibirás los avisos.', 'Le notifiche sono disattivate: i promemoria non arriveranno.', 'Notifikasi mati, jadi pengingat tidak akan muncul.', '通知已关闭，您将收不到提醒。', 'নোটিফিকেশন বন্ধ, তাই রিমাইন্ডার পৌঁছাবে না।', 'Уведомления выключены — напоминания не придут.', '通知がオフのため、リマインダーは届きません。'],
    'enable': ['تفعيل', 'Turn on', 'Activar', 'Attiva', 'Aktifkan', '开启', 'চালু করুন', 'Включить', 'オンにする'],
    'language': ['اللغة', 'Language', 'Idioma', 'Lingua', 'Bahasa', '语言', 'ভাষা', 'Язык', '言語'],
    'narration': ['الرواية', 'Narration', 'Narración', 'Narrazione', 'Riwayat', '传述', 'রেওয়ায়েত', 'Риваят', '伝承'],
    'surahNameSize': ['حجم العناوين', 'Title size', 'Tamaño de títulos', 'Dimensione titoli', 'Ukuran judul', '标题字号', 'শিরোনামের আকার', 'Размер заголовков', 'タイトルの大きさ'],
    'verseSize': ['حجم خط الآيات', 'Verse size', 'Tamaño de aleyas', 'Dimensione versetti', 'Ukuran ayat', '经文字号', 'আয়াতের আকার', 'Размер аятов', '節の大きさ'],
    'surahLayout': ['عرض قائمة السور', 'Surah list layout', 'Vista de la lista de suras', 'Layout elenco sure', 'Tata letak daftar surah', '章列表布局', 'সূরা তালিকার বিন্যাস', 'Вид списка сур', '章リストの表示'],
    'layoutList': ['قائمة', 'List', 'Lista', 'Elenco', 'Daftar', '列表', 'তালিকা', 'Список', 'リスト'],
    'layoutGrid': ['شبكة', 'Grid', 'Cuadrícula', 'Griglia', 'Kisi', '网格', 'গ্রিড', 'Сетка', 'グリッド'],
    'layoutCompact': ['مضغوط', 'Compact', 'Compacta', 'Compatta', 'Ringkas', '紧凑', 'সংক্ষিপ্ত', 'Компактно', 'コンパクト'],
    'translucentBar': ['شريط تنقل شفاف', 'Translucent tab bar', 'Barra de pestañas translúcida', 'Barra schede traslucida', 'Bilah tab tembus pandang', '半透明标签栏', 'স্বচ্ছ ট্যাব বার', 'Полупрозрачная панель вкладок', '半透明のタブバー'],
    'translucentBarHint': ['يظهر المحتوى خلف الشريط أثناء التمرير', 'Content shows through the bar as you scroll', 'El contenido se ve tras la barra al desplazarte', 'Il contenuto si intravede dietro la barra', 'Konten terlihat di balik bilah saat menggulir', '滚动时内容会透过标签栏显示', 'স্ক্রল করার সময় বারের পেছনে কনটেন্ট দেখা যায়', 'Содержимое видно сквозь панель при прокрутке', 'スクロール中、バーの後ろに内容が透けて見えます'],
    'reading': ['القراءة', 'Reading', 'Lectura', 'Lettura', 'Bacaan', '阅读', 'পাঠ', 'Чтение', '読書'],
    'settingsSaved': ['تم حفظ الإعدادات', 'Settings saved', 'Ajustes guardados', 'Impostazioni salvate', 'Pengaturan disimpan', '设置已保存', 'সেটিংস সংরক্ষিত হয়েছে', 'Настройки сохранены', '設定を保存しました'],
    'welcomeTitle': ['أهلًا بك في رسالة', 'Welcome to Risala', 'Te damos la bienvenida a Risala', 'Ti diamo il benvenuto in Risala', 'Selamat datang di Risala', '欢迎使用 Risala', 'রিসালায় স্বাগতম', 'Добро пожаловать в Рисаля', 'リサーラへようこそ'],
    'welcomeBody': ['القرآن والحديث والأذكار والقبلة في مكان واحد.', 'Quran, hadith, adhkar and Qibla in one place.', 'Corán, hadices, adhkar y alquibla en un solo lugar.', 'Corano, hadith, adhkar e Qibla in un unico posto.', "Al-Qur'an, hadis, zikir, dan kiblat dalam satu tempat.", '古兰经、圣训、赞念与朝向，尽在一处。', 'কুরআন, হাদিস, যিকির ও কিবলা এক জায়গায়।', 'Коран, хадисы, азкары и Кибла в одном месте.', 'クルアーン、ハディース、ズィクル、キブラをひとつに。'],
    'changeLater': ['يمكنك تغيير اللغة والرواية لاحقًا من الإعدادات.', 'You can change both later in Settings.', 'Puedes cambiar ambos más tarde en Ajustes.', 'Puoi cambiarli più tardi nelle Impostazioni.', 'Keduanya dapat diubah nanti di Pengaturan.', '之后可在“设置”中更改这两项。', 'পরে সেটিংস থেকে দুটোই বদলাতে পারবেন।', 'Оба параметра можно изменить позже в Настройках.', 'どちらも後から「設定」で変更できます。'],
    'start': ['ابدأ', 'Get started', 'Empezar', 'Inizia', 'Mulai', '开始', 'শুরু করুন', 'Начать', 'はじめる'],
    'skip': ['تخطي', 'Skip', 'Omitir', 'Salta', 'Lewati', '跳过', 'এড়িয়ে যান', 'Пропустить', 'スキップ'],
    'next': ['التالي', 'Next', 'Siguiente', 'Avanti', 'Berikutnya', '下一步', 'পরবর্তী', 'Далее', '次へ'],
    'done': ['تم', 'Done', 'Listo', 'Fine', 'Selesai', '完成', 'সম্পন্ন', 'Готово', '完了'],
    'stepOf': ['{a} من {b}', '{a} of {b}', '{a} de {b}', '{a} di {b}', '{a} dari {b}', '{a} / {b}', '{b}-এর মধ্যে {a}', '{a} из {b}', '{a} / {b}'],
    'continueLabel': ['متابعة', 'Continue', 'Continuar', 'Continua', 'Lanjutkan', '继续', 'চালিয়ে যান', 'Продолжить', '続ける'],
    'todayGoal': ['هدف اليوم', 'Today’s goal', 'Meta de hoy', 'Obiettivo di oggi', 'Target hari ini', '今日目标', 'আজকের লক্ষ্য', 'Цель на сегодня', '今日の目標'],
    'goalDone': ['أتممت هدف اليوم', 'Today’s goal is complete', 'Meta de hoy cumplida', 'Obiettivo di oggi raggiunto', 'Target hari ini tercapai', '今日目标已完成', 'আজকের লক্ষ্য পূর্ণ হয়েছে', 'Цель на сегодня выполнена', '今日の目標を達成しました'],
    'minutesOf': ['{a} من {b} دقائق', '{a} of {b} min', '{a} de {b} min', '{a} di {b} min', '{a} dari {b} mnt', '{a} / {b} 分钟', '{b} মিনিটের মধ্যে {a}', '{a} из {b} мин', '{a} / {b} 分'],
    'eidGreeting': ['عيد مبارك', 'Eid Mubarak', 'Eid Mubarak', 'Eid Mubarak', 'Selamat Hari Raya', '开斋节吉庆', 'ঈদ মোবারক', 'Ид Мубарак', 'イード・ムバーラク'],
  };
}
