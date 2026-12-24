import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Notification preferences saved on this phone with SharedPreferences.
/// (These are simple local preferences; the backend is not involved.)
class SettingsProvider extends ChangeNotifier {
  static const sessionSummary = 'session_summary';
  static const personalBest = 'personal_best';

  /// key -> (title, description)
  static const keys = {
    sessionSummary: ('Session summary', 'Show a summary of your statistics when you end a session.'),
    personalBest: ('Personal best alerts', 'Show a message when a delivery beats your best recorded speed.'),
  };

  final Map<String, bool> _values = {for (final k in keys.keys) k: true};
  SharedPreferences? _prefs;

  bool value(String key) => _values[key] ?? false;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    for (final key in keys.keys) {
      _values[key] = _prefs!.getBool('pref_$key') ?? true;
    }
    notifyListeners();
  }

  Future<void> set(String key, bool enabled) async {
    _values[key] = enabled;
    notifyListeners();
    await (_prefs ?? await SharedPreferences.getInstance()).setBool('pref_$key', enabled);
  }
}
