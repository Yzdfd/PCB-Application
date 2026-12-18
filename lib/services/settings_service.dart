import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const double defaultThreshold = 0.25;
  static const _key = 'conf_threshold';

  static Future<double> getThreshold() async {
    final p = await SharedPreferences.getInstance();
    return p.getDouble(_key) ?? defaultThreshold;
  }

  static Future<void> setThreshold(double v) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble(_key, v);
  }
}