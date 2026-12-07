class CampusLocations {
  CampusLocations._();

  static final Map<String, List<String>> groups = {
    '7th Floor': [
      '7th Floor Canteen',
      '7th Floor - Auditorium',
      '7th Floor - Ladies Restroom',
      '7th Floor - Gents Restroom',
    ],
    '10th Floor': [
      for (var n = 1001; n <= 1009; n++) '10th Floor - Room $n',
      '10th Floor - Ladies Restroom',
      '10th Floor - Gents Restroom',
      '10th Floor - Faculty Room',
    ],
    '16th Floor': [
      for (var n = 1601; n <= 1609; n++) '16th Floor - Room $n',
      '16th Floor - Ladies Restroom',
      '16th Floor - Gents Restroom',
    ],
    'Other places': [
      'Library',
    ],
  };

  static List<String> get all =>
      groups.values.expand((places) => places).toList();

  static String compose(String place, String detail) {
    final spot = detail.trim();
    return spot.isEmpty ? place : '$place - $spot';
  }

  static List<String> search(String query) {
    final tokens = _words(query);
    if (tokens.isEmpty) return all;
    return all.where((place) {
      final words = _words('$place ${_keywords(place)}');
      return tokens.every((t) => words.any((w) => w.startsWith(t)));
    }).toList();
  }

  static List<String> _words(String text) {
    return text
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.isNotEmpty)
        .toList();
  }

  static String _keywords(String place) {
    final p = place.toLowerCase();
    final extra = <String>[];
    if (p.contains('restroom')) extra.add('cr comfort room toilet bathroom');
    if (p.contains('gents')) extra.add('men male man boys');
    if (p.contains('ladies')) extra.add('women female woman girls lady');
    if (p.contains('canteen')) extra.add('cafeteria food');
    return extra.join(' ');
  }
}