/// 跨平台键值存储入口：Web 用 localStorage，其它平台用 SharedPreferences
library;

import 'kv_store_base.dart';
import 'kv_store_io.dart'
    if (dart.library.js_interop) 'kv_store_web.dart' as impl;

export 'kv_store_base.dart';

Future<KeyValueStore> createKeyValueStore() => impl.createStore();
