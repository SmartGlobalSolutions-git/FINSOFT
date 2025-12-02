import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsService {
  static const String _cidKey = 'cid';
  static const String _ledIdKey = 'led_id';
  static const String _ltKey = 'lt';
  static const String _lnKey = 'ln';
  static const String _deviceIdKey = 'device_id';

  static Future<void> saveUserData({
    required String cid,
    required String ledId,
    required String lt,
    required String ln,
    required String deviceId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cidKey, cid);
    await prefs.setString(_ledIdKey, ledId);
    await prefs.setString(_ltKey, lt);
    await prefs.setString(_lnKey, ln);
    await prefs.setString(_deviceIdKey, deviceId);
  }

  static Future<Map<String, String>> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'cid': prefs.getString(_cidKey) ?? '21472147',
      'ledId': prefs.getString(_ledIdKey) ?? '1001',
      'lt': prefs.getString(_ltKey) ?? '1244',
      'ln': prefs.getString(_lnKey) ?? '4525',
      'deviceId': prefs.getString(_deviceIdKey) ?? '199',
    };
  }

  static Future<void> clearUserData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cidKey);
    await prefs.remove(_ledIdKey);
    await prefs.remove(_ltKey);
    await prefs.remove(_lnKey);
    await prefs.remove(_deviceIdKey);
  }
}