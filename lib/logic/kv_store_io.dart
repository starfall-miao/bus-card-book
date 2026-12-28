/// 非 Web 平台的键值存储（SharedPreferences）
library;

import 'package:shared_preferences/shared_preferences.dart';

import 'kv_store_base.dart';

class _SharedPrefsStore implements KeyValueStore {
  _SharedPrefsStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<String?> getString(String key) async => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }
}

Future<KeyValueStore> createStore() async {
  return _SharedPrefsStore(await SharedPreferences.getInstance());
}
