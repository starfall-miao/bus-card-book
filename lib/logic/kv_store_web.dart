/// Web 平台的键值存储：直接使用 localStorage（key 与 9.5 HTML 版一致）
library;

import 'package:web/web.dart' as web;

import 'kv_store_base.dart';

class _LocalStorageStore implements KeyValueStore {
  @override
  Future<String?> getString(String key) async {
    final value = web.window.localStorage.getItem(key);
    if (value != null) return value;
    // 兼容旧版 Flutter Web（shared_preferences 默认带 flutter. 前缀）遗留的数据
    return web.window.localStorage.getItem('flutter.$key');
  }

  @override
  Future<void> setString(String key, String value) async {
    web.window.localStorage.setItem(key, value);
  }

  @override
  Future<void> remove(String key) async {
    web.window.localStorage.removeItem(key);
  }
}

Future<KeyValueStore> createStore() async => _LocalStorageStore();
