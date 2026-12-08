import 'package:flutter/material.dart';
import 'package:risala/main.dart';
import 'package:risala/models/translation.dart';
import 'package:risala/translation/translation.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactDeveloperPage extends StatefulWidget {
  const ContactDeveloperPage({super.key});

  @override
  State<ContactDeveloperPage> createState() => _ContactDeveloperPageState();
}

class _ContactDeveloperPageState extends State<ContactDeveloperPage> {
  Translation? translation;

  // البريد الإلكتروني الخاص بالمطور.
  static const String developerEmail = 'ahmed.ishtiwi.47@gmail.com';

  // اسم مستخدم واتساب دون علامة @.
  // رابط wa.me باسم المستخدم مدعوم من واتساب عند تفعيل ميزة أسماء المستخدمين.
  static const String whatsappUsername = 'support_of_risala';

  Future<void> loadAllTranslations() async {
    try {
      final list = await loadTranslation(
        sharedPref.getString('selectedValue'),
      );

      if (!mounted || list.isEmpty) return;

      setState(() {
        translation = list.first;
      });
    } catch (_) {
      // تستمر الصفحة بالنصوص الاحتياطية إذا تعذّر تحميل ملف الترجمة.
    }
  }

  @override
  void initState() {
    super.initState();
    loadAllTranslations();
  }

  // محاولة فتح تطبيق خارجي أو رابط ويب.
  Future<bool> tryLaunchUri(Uri uri) async {
    try {
      return await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  // فتح الرابط وإظهار رسالة مترجمة عند الفشل.
  Future<void> openContactUri(Uri uri) async {
    final opened = await tryLaunchUri(uri);

    if (!opened && mounted) {
      showRisalaSnack(
        context,
        translation?.contactLaunchError ??
            'تعذّر فتح الرابط أو التطبيق. حاول مجددًا.',
        icon: Icons.link_off_rounded,
      );
    }
  }

  // فتح صفحة دعم رسالة على تيليجرام.
  Future<void> openTelegram() async {
    await openContactUri(
      Uri.parse('https://t.me/risala_support'),
    );
  }

  // فتح محادثة واتساب باستخدام اسم المستخدم بدل رقم الهاتف.
  Future<void> openWhatsApp() async {
    final username = whatsappUsername.trim().replaceFirst(RegExp(r'^@'), '');

    if (username.isEmpty) {
      showRisalaSnack(
        context,
        translation?.contactWhatsAppUsernameMissing ??
            'اسم مستخدم واتساب غير محدد.',
      );
      return;
    }

    // تنسيق الرابط حسب صيغة واتساب لأسماء المستخدمين: https://wa.me/Username
    final whatsappUri = Uri.https('wa.me', '/$username');
    await openContactUri(whatsappUri);
  }

  // فتح تطبيق البريد مع المستلم وموضوع الرسالة محددين مسبقًا.
  Future<void> openEmail() async {
    final emailUri = Uri(
      scheme: 'mailto',
      path: developerEmail,
      queryParameters: {
        'subject':
            translation?.contactEmailSubject ?? 'تواصل بخصوص تطبيق رسالة',
      },
    );

    await openContactUri(emailUri);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;

    return Scaffold(
      appBar: AppBar(
        title: Text(translation?.contactDeveloper ?? 'التواصل مع المطور'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          RSpace.gutter,
          RSpace.lg,
          RSpace.gutter,
          MediaQuery.paddingOf(context).bottom + RSpace.xxl,
        ),
        children: [
          Text(
            translation?.developerSupportTitle ??
                'هل واجهت مشكلة أو لديك اقتراح؟',
            style: t.display.copyWith(fontSize: 26),
          ),
          const SizedBox(height: RSpace.sm),
          Text(
            translation?.developerSupportDescription ??
                'يمكنك التواصل مباشرة مع مطور التطبيق للإبلاغ '
                    'عن الأخطاء أو إرسال الاقتراحات والملاحظات.',
            style: t.bodyMuted,
          ),
          const SizedBox(height: RSpace.xl),

          // What makes a report useful, said once, next to the actions.
          Container(
            padding: const EdgeInsets.all(RSpace.lg),
            decoration: BoxDecoration(
              color: p.highlight,
              borderRadius: BorderRadius.circular(RRadius.md),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline_rounded, color: p.accent),
                const SizedBox(width: RSpace.md),
                Expanded(
                  child: Text(
                    translation?.developerSupportHint ??
                        'يرجى وصف المشكلة بالتفصيل وإرفاق '
                            'صورة للشاشة إن أمكن.',
                    style: t.body.copyWith(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: RSpace.xl),
          RButton(
            label: translation?.contactViaWhatsApp ?? 'التواصل عبر واتساب',
            icon: Icons.chat_rounded,
            onPressed: openWhatsApp,
          ),
          const SizedBox(height: RSpace.md),
          RButton(
            label: translation?.contactViaTelegram ?? 'التواصل عبر تيليجرام',
            icon: Icons.send_rounded,
            kind: RButtonKind.secondary,
            onPressed: openTelegram,
          ),
          const SizedBox(height: RSpace.md),
          RButton(
            label: translation?.contactViaEmail ??
                'التواصل عبر البريد الإلكتروني',
            icon: Icons.mail_outline_rounded,
            kind: RButtonKind.secondary,
            onPressed: openEmail,
          ),
        ],
      ),
    );
  }
}
