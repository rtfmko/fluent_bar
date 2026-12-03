import 'package:fluent_bar/src/internal.dart';

/// What a screen reader says for a close button, by language. The same words as in Material.
const Map<String, String> _closeLabels = <String, String>{
  'af': 'Maak toe',
  'am': 'ዝጋ',
  'ar': 'الإغلاق',
  'as': 'বন্ধ কৰক',
  'az': 'Bağlayın',
  'be': 'Закрыць',
  'bg': 'Затваряне',
  'bn': 'বন্ধ করুন',
  'bo': 'སྒོ་རྒྱག་པ།',
  'bs': 'Zatvori',
  'ca': 'Tanca',
  'cs': 'Zavřít',
  'cy': 'Cau',
  'da': 'Luk',
  'de': 'Schließen',
  'el': 'Κλείσιμο',
  'es': 'Cerrar',
  'et': 'Sule',
  'eu': 'Itxi',
  'fa': 'بستن',
  'fi': 'Sulje',
  'fil': 'Isara',
  'fr': 'Fermer',
  'ga': 'Dún',
  'gl': 'Pechar',
  'gsw': 'Schließen',
  'gu': 'બંધ કરો',
  'he': 'סגירה',
  'hi': 'बंद करें',
  'hr': 'Zatvori',
  'hu': 'Bezárás',
  'hy': 'Փակել',
  'id': 'Tutup',
  'is': 'Loka',
  'it': 'Chiudi',
  'ja': '閉じる',
  'ka': 'დახურვა',
  'kk': 'Жабу',
  'km': 'បិទ',
  'kn': 'ಮುಚ್ಚಿರಿ',
  'ko': '닫기',
  'ky': 'Жабуу',
  'lo': 'ປິດ',
  'lt': 'Uždaryti',
  'lv': 'Aizvērt',
  'mk': 'Затвори',
  'ml': 'അടയ്ക്കുക',
  'mn': 'Хаах',
  'mr': 'बंद करा',
  'ms': 'Tutup',
  'my': 'ပိတ်ရန်',
  'nb': 'Lukk',
  'ne': 'बन्द गर्नुहोस्',
  'nl': 'Sluiten',
  'no': 'Lukk',
  'or': 'ବନ୍ଦ କରନ୍ତୁ',
  'pa': 'ਬੰਦ ਕਰੋ',
  'pl': 'Zamknij',
  'ps': 'تړل',
  'pt': 'Fechar',
  'ro': 'Închideți',
  'ru': 'Закрыть',
  'si': 'වසන්න',
  'sk': 'Zavrieť',
  'sl': 'Zapri',
  'sq': 'Mbyll',
  'sr': 'Затвори',
  'sv': 'Stäng',
  'sw': 'Funga',
  'ta': 'மூடுக',
  'te': 'మూసివేయండి',
  'th': 'ปิด',
  'tl': 'Isara',
  'tr': 'Kapat',
  'ug': 'يېپىش',
  'uk': 'Закрити',
  'ur': 'بند کریں',
  'uz': 'Yopish',
  'vi': 'Đóng',
  'zh': '关闭',
  'zu': 'Vala',
};

/// The label of a close button in the app around [context]: from its Material localizations, or else
/// by its language; English for an unknown language.
String closeLabelOf(BuildContext context) => _appLabelOf(context) ?? _labelByLanguage(context);

/// Types of localizations without the label; a missing member is slow to find out.
final Set<Type> _withoutLabel = <Type>{};

/// The label of the app's own localizations. Those of Material are found by their member, without their type.
String? _appLabelOf(BuildContext context) {
  final Localizations? localizations = context.findAncestorWidgetOfExactType<Localizations>();
  if (localizations == null) return null;

  for (final LocalizationsDelegate<dynamic> delegate in localizations.delegates) {
    final Object? resources = Localizations.of<Object>(context, delegate.type);
    if (resources == null || _withoutLabel.contains(resources.runtimeType)) continue;

    try {
      // ignore: avoid_dynamic_calls
      final Object? label = (resources as dynamic).closeButtonLabel as Object?;
      // The English default says nothing about the language of the app.
      if (label is String && label.isNotEmpty && label != 'Close') return label;
    } on NoSuchMethodError {
      _withoutLabel.add(resources.runtimeType);
    } catch (_) {
      continue;
    }
  }
  return null;
}

String _labelByLanguage(BuildContext context) {
  final Locale? locale = Localizations.maybeLocaleOf(context);
  if (locale == null) return 'Close';

  final bool isTraditionalChinese = locale.languageCode == 'zh' && (locale.scriptCode == 'Hant' || (locale.scriptCode == null && const <String>{'TW', 'HK', 'MO'}.contains(locale.countryCode)));
  if (isTraditionalChinese) return '關閉';
  if (locale.languageCode == 'sr' && locale.scriptCode == 'Latn') return 'Zatvori';
  return _closeLabels[locale.languageCode] ?? 'Close';
}
