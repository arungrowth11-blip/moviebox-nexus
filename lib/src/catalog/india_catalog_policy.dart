/// Rules for recognising India-focused catalogue feeds from real addon manifests.
///
/// A source is included only when its configured addon or declared catalogue
/// identifies India/Indian cinema or an Indian language. This never manufactures
/// catalogue titles or playback URLs.
bool isIndianCatalogSource({
  required String addonName,
  required String catalogName,
  required String manifestUrl,
}) {
  final source = '$addonName $catalogName $manifestUrl'.toLowerCase();
  if (source.contains('indiastreams')) return true;
  return RegExp(
    r'\b(india|indian|bharat|bollywood|tollywood|kollywood|mollywood|sandalwood|'
    r'hindi|urdu|tamil|telugu|malayalam|kannada|bengali|bangla|marathi|'
    r'punjabi|gujarati|odia|assamese|manipuri|bhojpuri)\b',
  ).hasMatch(source);
}

class IndiaRestrictedServiceGroup {
  const IndiaRestrictedServiceGroup({
    required this.period,
    required this.basis,
    required this.services,
  });

  final String period;
  final String basis;
  final List<String> services;
}

/// Historical India restriction register. These names are informational only:
/// they are not registered as addons, stream sources or playback routes.
const List<IndiaRestrictedServiceGroup> indiaRestrictedServiceGroups = [
  IndiaRestrictedServiceGroup(
    period: 'March 2024',
    basis: 'Official Ministry / PIB action against 18 OTT platforms',
    services: [
      'Dreams Films',
      'Voovi',
      'Yessma',
      'Uncut Adda',
      'Tri Flicks',
      'X Prime',
      'Neon X VIP',
      'Besharams',
      'Hunters',
      'Rabbit',
      'Xtramood',
      'Nuefliks',
      'MoodX',
      'Mojflix',
      'Hot Shots VIP',
      'Fugi',
      'Chikooflix',
      'Prime Play',
    ],
  ),
  IndiaRestrictedServiceGroup(
    period: 'July 2025',
    basis: 'Official MIB annual-report list of 25 platforms',
    services: [
      'Big Shots App',
      'Desiflix',
      'Boomex',
      'NeonX VIP',
      'Navarasa Lite',
      'Gulab App',
      'Kangan App',
      'Bull App',
      'ShowHit',
      'Jalva App',
      'Wow Entertainment',
      'Look Entertainment',
      'Hitprime',
      'Fugi',
      'Feneo',
      'ShowX',
      'Sol Talkies',
      'Adda TV',
      'ALTT',
      'HotX VIP',
      'Hulchul App',
      'MoodX',
      'Triflicks',
      'ULLU',
      'Mojflix',
    ],
  ),
  IndiaRestrictedServiceGroup(
    period: 'February 2026',
    basis: 'Reported by Indian news outlets citing government officials',
    services: ['MoodXVIP', 'Koyal PlayPro', 'Digi MoviePlex', 'Feel', 'Jugnu'],
  ),
];
