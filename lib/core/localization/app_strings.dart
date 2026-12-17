import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/utils/app_constants.dart';
import 'package:personal_ai_assistant/core/utils/app_util.dart';

/// UI text in English and Arabic, picked from the app's current locale.
class AppStrings {
  const AppStrings._(this.isArabic);

  final bool isArabic;

  static AppStrings of(BuildContext context) =>
      AppStrings._(Localizations.localeOf(context).languageCode == 'ar');

  String _t(String en, String ar) => isArabic ? ar : en;

  /// The assistant's name: Khadeja / خديچة.
  String get assistantName =>
      _t(AppConstants.assistantNameEn, AppConstants.assistantNameAr);

  // Loading screen
  String get preparingDownload =>
      _t('Preparing download…', 'جارٍ تحضير التنزيل…');
  String get downloadingModel =>
      _t('Downloading model…', 'جارٍ تنزيل النموذج…');
  String get finishingUp => _t('Finishing up…', 'اللمسات الأخيرة…');
  String get worksOffline => _t('Works offline', 'يعمل دون إنترنت');
  String get private => _t('Private', 'خاص');
  String get onDevice => _t('On-device', 'على جهازك');
  String get oneTimeDownload => _t(
    'This is a one-time download. Keep the app open until it finishes.',
    'يتم التنزيل مرة واحدة فقط. أبقِ التطبيق مفتوحًا حتى ينتهي.',
  );

  // Chat
  String get messageHint => _t('Message', 'اكتب رسالة');
  String get send => _t('Send', 'إرسال');
  String get assistantTyping => _t('Assistant is typing', 'المساعد يكتب');
  String get removeImage => _t('Remove image', 'إزالة الصورة');
  String get startRecording => _t('Record voice message', 'تسجيل رسالة صوتية');
  String get stopRecording => _t('Stop recording', 'إيقاف التسجيل');
  String get recording => _t('Recording…', 'جارٍ التسجيل…');
  String get voiceMessage => _t('Voice message', 'رسالة صوتية');
  String get deleteRecording => _t('Delete recording', 'حذف التسجيل');
  String get transcribeRecording => _t('Convert to text', 'تحويل إلى نص');
  String transcribing(int? percent) => percent == null
      ? _t('Converting to text…', 'جارٍ التحويل إلى نص…')
      : _t(
          'Downloading speech model… $percent%',
          'جارٍ تنزيل نموذج الكلام… $percent%',
        );
  String get transcribeFailed => _t(
    "Couldn't convert the recording to text.",
    'تعذّر تحويل التسجيل إلى نص.',
  );

  // Settings drawer
  String get settings => _t('Settings', 'الإعدادات');
  String get thinkingMode => _t('Thinking mode', 'وضع التفكير');
  String get thinkingModeHint =>
      _t('Slower, more careful replies', 'ردود أبطأ لكن أدق');
  String get language => _t('Language', 'اللغة');
  String get theme => _t('Theme', 'المظهر');
  String themeName(String mode) => switch (mode) {
    'light' => _t('Light', 'فاتح'),
    'dark' => _t('Dark', 'داكن'),
    _ => _t('System', 'تلقائي'),
  };
  String get readAloudSection => _t('Reading aloud', 'القراءة بصوت عالٍ');

  // Thinking mode
  String get thinkingTurnedOn => _t(
    'Thinking on: replies are slower but more careful.',
    'تم تفعيل التفكير: الردود أبطأ لكن أدق.',
  );
  String get thinkingTurnedOff =>
      _t('Thinking off: faster replies.', 'تم إيقاف التفكير: ردود أسرع.');
  String get thinkingSwitchFailed =>
      _t("Couldn't switch thinking mode.", 'تعذّر تغيير وضع التفكير.');
  String get thinking => _t('Thinking…', 'يفكر…');
  String get thoughts => _t('Thoughts', 'التفكير');

  // Response time under a reply, e.g. "1m 23s" / "1د 23ث".
  String get responseTimeLabel => _t('Response time', 'مدة الرد');
  String responseTime(Duration elapsed) => AppUtil.formatElapsed(
    elapsed,
    hours: _t('h', 'س'),
    minutes: _t('m', 'د'),
    seconds: _t('s', 'ث'),
  );

  // Clear conversation
  String get clearChat => _t('Clear conversation', 'مسح المحادثة');
  String get clearChatTitle => _t('Clear conversation?', 'مسح المحادثة؟');
  String get clearChatMessage => _t(
    'All messages will be deleted and a new session will start. This can\'t be undone.',
    'سيتم حذف جميع الرسائل وبدء جلسة جديدة. لا يمكن التراجع عن ذلك.',
  );
  String get cancel => _t('Cancel', 'إلغاء');

  String get noReply => _t(
    "I couldn't answer that. Try again, or ask in a simpler way.",
    'لم أستطع الرد على ذلك. حاول مرة أخرى أو اسأل بطريقة أبسط.',
  );

  // MCP servers
  String get mcpServers => _t('MCP servers', 'خوادم MCP');
  String get mcpChangesNextChat => _t(
    'Saved. New or changed servers are used from the next new conversation.',
    'تم الحفظ. تُستخدم الخوادم الجديدة أو المعدّلة من المحادثة الجديدة القادمة.',
  );
  String get mcpManageServers => _t('Manage servers', 'إدارة الخوادم');
  String get mcpNotes => _t('Notes for the assistant', 'ملاحظات للمساعد');
  String get mcpNotesIntro => _t(
    'What the assistant should know when it uses each server, like your '
        'username or your main repository.',
    'ما يجب أن يعرفه المساعد عند استخدام كل خادم، مثل اسم المستخدم أو '
        'المستودع الرئيسي.',
  );
  String get mcpNotesHint => _t(
    'e.g. My GitHub username is octocat. My main repo is hello-world.',
    'مثال: اسم المستخدم على GitHub هو octocat. المستودع الرئيسي hello-world.',
  );
  String get mcpNotesNoServers =>
      _t('Add an MCP server first.', 'أضف خادم MCP أولاً.');
  String get mcpNotesSaved => _t(
    'Saved. Notes are used from the next new conversation.',
    'تم الحفظ. تُستخدم الملاحظات من المحادثة الجديدة القادمة.',
  );
  String get save => _t('Save', 'حفظ');

  // Message actions
  String get copy => _t('Copy', 'نسخ');
  String get copied => _t('Copied', 'تم النسخ');
  String get share => _t('Share', 'مشاركة');
  String get readAloud => _t('Read aloud', 'قراءة بصوت عالٍ');
  String get stopReading => _t('Stop reading', 'إيقاف القراءة');
  String readingSpeedName(String rate) => switch (rate) {
    'slow' => _t('Slow', 'بطيئة'),
    'fast' => _t('Fast', 'سريعة'),
    _ => _t('Normal', 'عادية'),
  };
  String preparingVoice(int? percent) => percent == null
      ? _t('Preparing voice…', 'جارٍ تجهيز الصوت…')
      : _t('Downloading voice… $percent%', 'جارٍ تنزيل الصوت… $percent%');
  String get readAloudFailed => _t(
    "Couldn't read this message aloud.",
    'تعذّرت قراءة الرسالة بصوت عالٍ.',
  );

  String get clear => _t('Clear', 'مسح');

  // Voice mode
  String get voiceMode => _t('Voice mode', 'الوضع الصوتي');
  String get voiceConversation => _t('Conversation', 'محادثة');
  String get voicePractice => _t('English practice', 'تمرين الإنجليزية');
  String get voiceListening => _t('Listening…', 'أستمع إليك…');
  String get voiceThinking => _t('Thinking…', 'أفكّر…');
  String get voiceSpeaking => _t('Speaking…', 'أتحدّث…');
  String get voiceStop => _t('Stop', 'إيقاف');
  String get voiceEnd => _t('End', 'إنهاء');
  String get voiceMicDenied => _t(
    'Allow the microphone in Settings to use voice mode.',
    'اسمح باستخدام الميكروفون من الإعدادات لاستخدام الوضع الصوتي.',
  );
  String get voiceFailed =>
      _t("Voice mode couldn't start.", 'تعذّر بدء الوضع الصوتي.');
  String get voiceTurnFailed => _t(
    'Sorry, something went wrong. Try again.',
    'عذرًا، حدث خطأ. حاول مرة أخرى.',
  );
  String get voiceRetry => _t('Try again', 'حاول مرة أخرى');

  // Empty chat
  String get emptyChatTitle =>
      _t("Hi, I'm $assistantName", 'مرحبًا، أنا $assistantName');
  String get emptyChatSubtitle => _t(
    'How can I help you today? I run privately on your device.',
    'كيف يمكنني مساعدتك اليوم؟ أعمل بخصوصية على جهازك.',
  );
  String get suggestWhatCanYouDo =>
      _t('What can you do?', 'ماذا يمكنك أن تفعل؟');
  String get suggestWeather =>
      _t("What's the weather in Cairo today?", 'كيف الطقس في القاهرة اليوم؟');
  String get suggestExplain => _t(
    'Explain how the internet works in simple words',
    'اشرح كيف يعمل الإنترنت بكلمات بسيطة',
  );
  String get suggestWrite => _t(
    'Write a short, friendly birthday message for a friend',
    'اكتب رسالة تهنئة قصيرة ولطيفة بعيد ميلاد صديق',
  );
  String get suggestWorkout => _t(
    'Give me a 20-minute home workout with no equipment',
    'اقترح عليّ تمرينًا منزليًا مدته ٢٠ دقيقة بدون أدوات',
  );
  String get suggestDinner => _t(
    'Suggest 5 quick and easy dinner ideas',
    'اقترح ٥ أفكار سريعة وسهلة للعشاء',
  );

  // Weather card
  String get feelsLike => _t('Feels like', 'الإحساس الحراري');
  String get humidity => _t('Humidity', 'الرطوبة');
  String get wind => _t('Wind', 'الرياح');
  String get kmPerHour => _t('km/h', 'كم/س');

  /// Label for a weather condition, by its enum name (`clear`, `rain`, …).
  String weatherCondition(String name) => switch (name) {
    'clear' => _t('Clear', 'صافٍ'),
    'partlyCloudy' => _t('Partly cloudy', 'غائم جزئيًا'),
    'cloudy' => _t('Cloudy', 'غائم'),
    'fog' => _t('Fog', 'ضباب'),
    'drizzle' => _t('Drizzle', 'رذاذ'),
    'rain' => _t('Rain', 'ممطر'),
    'snow' => _t('Snow', 'ثلج'),
    'thunderstorm' => _t('Thunderstorm', 'عاصفة رعدية'),
    _ => _t('Unknown', 'غير معروف'),
  };

  // Prayer times card
  String get prayerTimes => _t('Prayer times', 'مواقيت الصلاة');
  String get nextPrayer => _t('Next', 'القادمة');

  /// Name of a prayer, by its enum name (`fajr`, `asr`, …).
  String prayerName(String name) => switch (name) {
    'fajr' => _t('Fajr', 'الفجر'),
    'sunrise' => _t('Sunrise', 'الشروق'),
    'dhuhr' => _t('Dhuhr', 'الظهر'),
    'asr' => _t('Asr', 'العصر'),
    'maghrib' => _t('Maghrib', 'المغرب'),
    'isha' => _t('Isha', 'العشاء'),
    _ => name,
  };

  /// How long until the next prayer: "in 2 h 15 min" / "بعد 2 س 15 د".
  String timeLeft(int hours, int minutes) {
    if (hours == 0) return _t('in $minutes min', 'بعد $minutes د');
    if (minutes == 0) return _t('in $hours h', 'بعد $hours س');
    return _t('in $hours h $minutes min', 'بعد $hours س $minutes د');
  }
}
