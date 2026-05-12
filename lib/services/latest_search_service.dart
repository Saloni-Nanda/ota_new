import 'package:shared_preferences/shared_preferences.dart';

class LatestSearchService {
  static const String _homeKey = 'latest_search_cities_home';
  static const String _listKey = 'latest_search_cities_list';

  /// Use different keys for home-page searches vs list-page searches.
  /// (As requested: different shared preference variable for both.)
  String _key({required bool fromHomePage}) =>
      fromHomePage ? _homeKey : _listKey;

  Future<List<String>> getLatestCities({required bool fromHomePage}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key(fromHomePage: fromHomePage)) ?? <String>[];
  }

  /// Saves city with max 5, de-duplicates and keeps most-recent-first.
  Future<void> saveCity({
    required String city,
    required bool fromHomePage,
  }) async {
    final clean = city.trim();
    if (clean.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final key = _key(fromHomePage: fromHomePage);
    final current = prefs.getStringList(key) ?? <String>[];

    // De-dupe (case-insensitive) but preserve original casing from input.
    final existingIndex = current.indexWhere(
      (c) => c.toLowerCase() == clean.toLowerCase(),
    );
    if (existingIndex != -1) {
      current.removeAt(existingIndex);
    }

    current.insert(0, clean);

    if (current.length > 5) {
      current.removeRange(5, current.length);
    }

    await prefs.setStringList(key, current);
  }

  Future<void> clear({required bool fromHomePage}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(fromHomePage: fromHomePage));
  }
}

