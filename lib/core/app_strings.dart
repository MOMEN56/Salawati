abstract final class AppStrings {
  static const appTitle = 'صلوات المسلم';
  static const arabicAppName = 'صلواتي';
  static const noConnection =
      'حدث خطأ أثناء جلب البيانات\n، تحقق من الاتصال بالإنترنت.';
  static const retry = 'إعادة المحاولة';
  static const settings = 'الإعدادات';
  static const governorate = 'المحافظة';
  static const reminder = 'تنبيه الصلاة';
  static const adhan = 'أذان الصلاة';
  static const dua = 'دعاء بعد الأذان';
  static String countdown(String event) => event == 'Sunrise'
      ? 'الوقت المتبقي على الشروق'
      : 'الوقت المتبقي على صلاة ${prayers[event]!}';
  static const notifications =
      'اسمح بالإشعارات لعرض زر إيقاف الصوت أثناء الصلاة';
  static const exact = 'اسمح بالمنبّهات والتذكيرات لتشغيل الصوت في موعد الصلاة';
  static const audioError = 'تعذّر ضبط التنبيهات. أعد المحاولة.';
  static const androidOnly = 'تنبيهات الصوت متاحة على أندرويد فقط';
  static const cacheWarning =
      'تعذّر تحميل الشهر القادم. تحقّق من الاتصال وأعد المحاولة.';

  static const prayers = {
    'Fajr': 'الفجر',
    'Sunrise': 'الشروق',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };

  // The API uses the governorate capital to calculate the local calendar.
  static const governorates = {
    'Alexandria': 'اسكندرية',
    'Cairo': 'القاهرة',
    'Giza': 'الجيزة',
    'Mansoura': 'الدقهلية',
    'Zagazig': 'الشرقية',
    'Tanta': 'الغربية',
    'Shibin El Kom': 'المنوفية',
    'Banha': 'القليوبية',
    'Damanhur': 'البحيرة',
    'Kafr El Sheikh': 'كفر الشيخ',
    'Damietta': 'دمياط',
    'Port Said': 'بورسعيد',
    'Ismailia': 'الإسماعيلية',
    'Suez': 'السويس',
    'Faiyum': 'الفيوم',
    'Beni Suef': 'بني سويف',
    'Minya': 'المنيا',
    'Asyut': 'أسيوط',
    'Sohag': 'سوهاج',
    'Qena': 'قنا',
    'Luxor': 'الأقصر',
    'Aswan': 'أسوان',
    'Hurghada': 'البحر الأحمر',
    'Kharga': 'الوادي الجديد',
    'Marsa Matruh': 'مطروح',
    'Arish': 'شمال سيناء',
    'El Tor': 'جنوب سيناء',
  };
}
