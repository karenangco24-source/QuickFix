/// Choices for the Location field on the report form.
/// To add a place, add one line to the right group below.
class CampusLocations {
  CampusLocations._();

  /// Group title -> places in that group (shown in this order).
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

  /// Joins the chosen place and the optional "specific spot" into one text.
  /// Example: "10th Floor - Room 1001 - near the door".
  static String compose(String place, String detail) {
    final spot = detail.trim();
    return spot.isEmpty ? place : '$place - $spot';
  }

  /// Places that match what the student typed. Every typed word must match
  /// the start of a word in the place name (or in its hidden keywords),
  /// so "1005", "7th", "restroom", "cr", "female" and "lib" all work.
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

  /// Extra words people might type that are not in the place name.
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