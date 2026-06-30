class CountryModel {
  final String name;
  final String isoCode; // e.g. "US"
  final String dialCode; // e.g. "+1"

  const CountryModel({
    required this.name,
    required this.isoCode,
    required this.dialCode,
  });

  String get flagAsset => 'assets/flags/${isoCode.toLowerCase()}.png';

  static const List<CountryModel> allCountries = [
    CountryModel(name: 'United States', isoCode: 'US', dialCode: '+1'),
    CountryModel(name: 'United Kingdom', isoCode: 'GB', dialCode: '+44'),
    CountryModel(name: 'India', isoCode: 'IN', dialCode: '+91'),
    CountryModel(name: 'Canada', isoCode: 'CA', dialCode: '+1'),
    CountryModel(name: 'Australia', isoCode: 'AU', dialCode: '+61'),
    CountryModel(name: 'Germany', isoCode: 'DE', dialCode: '+49'),
    CountryModel(name: 'France', isoCode: 'FR', dialCode: '+33'),
    CountryModel(name: 'Japan', isoCode: 'JP', dialCode: '+81'),
    CountryModel(name: 'Brazil', isoCode: 'BR', dialCode: '+55'),
    CountryModel(name: 'South Africa', isoCode: 'ZA', dialCode: '+27'),
    CountryModel(name: 'Saudi Arabia', isoCode: 'SA', dialCode: '+966'),
    CountryModel(name: 'United Arab Emirates', isoCode: 'AE', dialCode: '+971'),
    CountryModel(name: 'Pakistan', isoCode: 'PK', dialCode: '+92'),
    CountryModel(name: 'Bangladesh', isoCode: 'BD', dialCode: '+880'),
    CountryModel(name: 'Russia', isoCode: 'RU', dialCode: '+7'),
    CountryModel(name: 'China', isoCode: 'CN', dialCode: '+86'),
    CountryModel(name: 'Argentina', isoCode: 'AR', dialCode: '+54'),
    CountryModel(name: 'Austria', isoCode: 'AT', dialCode: '+43'),
    CountryModel(name: 'Belgium', isoCode: 'BE', dialCode: '+32'),
    CountryModel(name: 'Switzerland', isoCode: 'CH', dialCode: '+41'),
    CountryModel(name: 'Chile', isoCode: 'CL', dialCode: '+56'),
    CountryModel(name: 'Colombia', isoCode: 'CO', dialCode: '+57'),
    CountryModel(name: 'Denmark', isoCode: 'DK', dialCode: '+45'),
    CountryModel(name: 'Egypt', isoCode: 'EG', dialCode: '+20'),
    CountryModel(name: 'Spain', isoCode: 'ES', dialCode: '+34'),
    CountryModel(name: 'Finland', isoCode: 'FI', dialCode: '+358'),
    CountryModel(name: 'Greece', isoCode: 'GR', dialCode: '+30'),
    CountryModel(name: 'Hong Kong', isoCode: 'HK', dialCode: '+852'),
    CountryModel(name: 'Indonesia', isoCode: 'ID', dialCode: '+62'),
    CountryModel(name: 'Ireland', isoCode: 'IE', dialCode: '+353'),
    CountryModel(name: 'Israel', isoCode: 'IL', dialCode: '+972'),
    CountryModel(name: 'Italy', isoCode: 'IT', dialCode: '+39'),
    CountryModel(name: 'South Korea', isoCode: 'KR', dialCode: '+82'),
    CountryModel(name: 'Kuwait', isoCode: 'KW', dialCode: '+965'),
    CountryModel(name: 'Sri Lanka', isoCode: 'LK', dialCode: '+94'),
    CountryModel(name: 'Mexico', isoCode: 'MX', dialCode: '+52'),
    CountryModel(name: 'Malaysia', isoCode: 'MY', dialCode: '+60'),
    CountryModel(name: 'Netherlands', isoCode: 'NL', dialCode: '+31'),
    CountryModel(name: 'Norway', isoCode: 'NO', dialCode: '+47'),
    CountryModel(name: 'New Zealand', isoCode: 'NZ', dialCode: '+64'),
    CountryModel(name: 'Philippines', isoCode: 'PH', dialCode: '+63'),
    CountryModel(name: 'Poland', isoCode: 'PL', dialCode: '+48'),
    CountryModel(name: 'Portugal', isoCode: 'PT', dialCode: '+351'),
    CountryModel(name: 'Qatar', isoCode: 'QA', dialCode: '+974'),
    CountryModel(name: 'Singapore', isoCode: 'SG', dialCode: '+65'),
    CountryModel(name: 'Sweden', isoCode: 'SE', dialCode: '+46'),
    CountryModel(name: 'Thailand', isoCode: 'TH', dialCode: '+66'),
    CountryModel(name: 'Turkey', isoCode: 'TR', dialCode: '+90'),
    CountryModel(name: 'Ukraine', isoCode: 'UA', dialCode: '+380'),
    CountryModel(name: 'Vietnam', isoCode: 'VN', dialCode: '+84'),
  ];
}
