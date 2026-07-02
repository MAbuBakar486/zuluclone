import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LocalizationService {
  final Map<String, String> _localizedStrings;

  LocalizationService(this._localizedStrings);

  static Future<LocalizationService> load() async {
    try {
      print('Loading localization from lib/en.json...');
      final jsonString = await rootBundle.loadString('lib/en.json');
      print('Loaded JSON string: \${jsonString.substring(0, 50)}...');
      final Map<String, dynamic> jsonMap = json.decode(jsonString);
      final localizedStrings = jsonMap.map((key, value) {
        return MapEntry(key, value.toString());
      });
      print('Parsed \${localizedStrings.length} keys');
      return LocalizationService(localizedStrings);
    } catch (e) {
      print('Error loading localization: \$e');
      // Fallback in case of error loading asset
      return LocalizationService({});
    }
  }

  String translate(String key, {List<String>? args}) {
    String value = _localizedStrings[key] ?? key;
    if (args != null) {
      for (int i = 0; i < args.length; i++) {
        value = value.replaceAll('{$i}', args[i]);
      }
    }
    return value;
  }
}

final localizationProvider = Provider<LocalizationService>((ref) {
  throw UnimplementedError('Initialize localizationProvider in main()');
});
