/// 全局状态：车辆列表、多级树分组、筛选、持久化、自动备份（对齐 V9.5）
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../logic/import_parser.dart';
import '../logic/kv_store.dart';
import '../model/vehicle.dart';

enum GroupBy { route, model, company, region }

enum SortBy { name, count }

/// 树节点渲染条目：分支头（可折叠）或叶子（卡片块）
class TreeEntry {
  final bool isLeaf;
  final String label;
  final int depth;
  final String? stateKey;
  final bool expanded;
  final int total;
  final int done;
  final List<Vehicle> vehicles;

  const TreeEntry.branch({
    required this.label,
    required this.depth,
    required this.stateKey,
    required this.expanded,
    required this.total,
    required this.done,
  })  : isLeaf = false,
        vehicles = const [];

  const TreeEntry.leaf({
    required this.label,
    required this.depth,
    required this.vehicles,
    required this.total,
    required this.done,
  })  : isLeaf = true,
        stateKey = null,
        expanded = false;
}

/// 统计聚合行
class StatRow {
  final String key;
  final int total;
  final int done;
  const StatRow(this.key, this.total, this.done);

  double get pct => total == 0 ? 0 : done / total;
}

/// 自动备份信息
class BackupInfo {
  final DateTime time;
  final int count;
  const BackupInfo(this.time, this.count);
}

/// 名称排序：数字按数值比较（1路 < 2路 < 10路），其余按字符比较
int naturalCompare(String a, String b) {
  final re = RegExp(r'\d+|\D+');
  final pa = re.allMatches(a).map((m) => m.group(0)!).toList();
  final pb = re.allMatches(b).map((m) => m.group(0)!).toList();
  final n = pa.length < pb.length ? pa.length : pb.length;
  for (var i = 0; i < n; i++) {
    final x = pa[i];
    final y = pb[i];
    final xi = int.tryParse(x);
    final yi = int.tryParse(y);
    if (xi != null && yi != null) {
      if (xi != yi) return xi.compareTo(yi);
    } else {
      final c = x.toLowerCase().compareTo(y.toLowerCase());
      if (c != 0) return c;
    }
  }
  return pa.length.compareTo(pb.length);
}

class VehicleProvider extends ChangeNotifier {
  static const String storeKey = 'busData_v9';
  static const String legacyV8Key = 'busData_v8';
  static const String legacyV6Key = 'busData_v6';
  static const String _expandKey = 'busExpand_v9';
  static const String _backupKey = 'busBackup_v9';
  static const String _backupMetaKey = 'busBackupMeta_v9';
  static const Duration _backupInterval = Duration(minutes: 5);
  static const int _maxBackups = 5;

  List<Vehicle> _vehicles = [];
  bool _loaded = false;
  KeyValueStore? _store;

  final Map<String, bool> _expanded = {};
  final Set<String> _statusFilters = {};
  bool _onlyUnassigned = false;

  String _searchPlate = '';
  String _searchRoute = '';
  String _searchId = '';
  String _filterRegion = '全部';
  GroupBy _groupBy = GroupBy.route;
  SortBy _sortBy = SortBy.name;

  List<Vehicle>? _filteredCache;
  List<TreeEntry>? _treeCache;

  // ---------------- 只读状态 ----------------
  bool get loaded => _loaded;
  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);
  bool get onlyUnassigned => _onlyUnassigned;
  Set<String> get statusFilters => Set.unmodifiable(_statusFilters);
  String get searchPlate => _searchPlate;
  String get searchRoute => _searchRoute;
  String get searchId => _searchId;
  String get filterRegion => _filterRegion;
  GroupBy get groupBy => _groupBy;
  SortBy get sortBy => _sortBy;

  int get totalCount => _vehicles.length;
  int get shotCount => _vehicles.where((v) => v.isShot).length;
  int get unassignedCount => _vehicles.where((v) => v.route == '待分配').length;
  int get filteredUnassignedCount =>
      filteredVehicles.where((v) => v.route == '待分配').length;

  int shotCountOf(Iterable<Vehicle> list) =>
      list.where((v) => v.isShot).length;

  int statusCount(Iterable<Vehicle> list, String status) =>
      list.where((v) => v.status == status).length;

  List<String> get uniqueRegions {
    final regions = <String>{};
    for (final v in _vehicles) {
      regions.add(v.region.isEmpty ? '未分类地区' : v.region);
    }
    return ['全部', ...regions];
  }

  List<String> get uniqueModels {
    final models = <String>{};
    for (final v in _vehicles) {
      models.add(v.model.isEmpty ? '未分类车型' : v.model);
    }
    return models.toList();
  }

  List<String> get uniqueRegionsWithoutAll =>
      uniqueRegions.where((r) => r != '全部').toList();

  // ---------------- 加载与持久化 ----------------
  Future<KeyValueStore> _getStore() async =>
      _store ??= await createKeyValueStore();

  Future<void> load() async {
    final store = await _getStore();
    var source = await store.getString(storeKey);
    var migrated = false;
    if (source == null || source.isEmpty) {
      source = await store.getString(legacyV8Key);
      if (source != null && source.isNotEmpty) migrated = true;
    }
    if (source == null || source.isEmpty) {
      source = await store.getString(legacyV6Key);
      if (source != null && source.isNotEmpty) migrated = true;
    }
    _vehicles = _decodeVehicleList(source);
    _expanded
      ..clear()
      ..addAll(_decodeExpanded(await store.getString(_expandKey)));
    _loaded = true;
    _invalidate();
    notifyListeners();
    if (migrated && _vehicles.isNotEmpty) {
      unawaited(_persist(snapshot: false));
    }
  }

  List<Vehicle> _decodeVehicleList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => Vehicle.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Map<String, bool> _decodeExpanded(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {
          for (final e in decoded.entries) e.key.toString(): e.value == true,
        };
      }
    } catch (_) {
      // ignore corrupt expand state
    }
    return {};
  }

  Future<void> _persist({bool snapshot = true}) async {
    try {
      final store = await _getStore();
      await store.setString(
        storeKey,
        jsonEncode(_vehicles.map((v) => v.toJson()).toList()),
      );
      if (snapshot) await _maybeSnapshot(store);
    } catch (_) {
      // 存储失败不影响内存中的使用
    }
  }

  /// 自动备份：至少间隔 5 分钟保存一次，保留最近 5 份快照
  Future<void> _maybeSnapshot(KeyValueStore store) async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      var last = 0;
      final metaRaw = await store.getString(_backupMetaKey);
      if (metaRaw != null && metaRaw.isNotEmpty) {
        final meta = jsonDecode(metaRaw);
        if (meta is Map && meta['last'] is num) {
          last = (meta['last'] as num).toInt();
        }
      }
      if (last != 0 && now - last < _backupInterval.inMilliseconds) return;

      List<dynamic> snaps = [];
      final raw = await store.getString(_backupKey);
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) snaps = decoded;
        } catch (_) {
          snaps = [];
        }
      }
      snaps.add({
        't': now,
        'count': _vehicles.length,
        'data': _vehicles.map((v) => v.toJson()).toList(),
      });
      while (snaps.length > _maxBackups) {
        snaps.removeAt(0);
      }
      await store.setString(_backupKey, jsonEncode(snaps));
      await store.setString(_backupMetaKey, jsonEncode({'last': now}));
    } catch (_) {
      // 备份失败不影响主数据
    }
  }

  Future<void> _persistExpanded() async {
    try {
      final store = await _getStore();
      await store.setString(_expandKey, jsonEncode(_expanded));
    } catch (_) {
      // ignore
    }
  }

  void _invalidate() {
    _filteredCache = null;
    _treeCache = null;
  }

  // ---------------- 搜索 / 筛选 / 分组 ----------------
  void setSearchPlate(String v) {
    final up = v.toUpperCase();
    if (up == _searchPlate) return;
    _searchPlate = up;
    _invalidate();
    notifyListeners();
  }

  void setSearchRoute(String v) {
    final up = v.toUpperCase();
    if (up == _searchRoute) return;
    _searchRoute = up;
    _invalidate();
    notifyListeners();
  }

  void setSearchId(String v) {
    final up = v.toUpperCase();
    if (up == _searchId) return;
    _searchId = up;
    _invalidate();
    notifyListeners();
  }

  void clearSearch() {
    _searchPlate = '';
    _searchRoute = '';
    _searchId = '';
    _invalidate();
    notifyListeners();
  }

  void setFilterRegion(String v) {
    if (v == _filterRegion) return;
    _filterRegion = v;
    _invalidate();
    notifyListeners();
  }

  void setGroupBy(GroupBy g) {
    if (g == _groupBy) return;
    _groupBy = g;
    // 9.5：切换分组方式时清空展开状态（树结构变了，旧路径失效）
    _expanded.clear();
    _invalidate();
    notifyListeners();
    unawaited(_persistExpanded());
  }

  void setSortBy(SortBy s) {
    if (s == _sortBy) return;
    _sortBy = s;
    _invalidate();
    notifyListeners();
  }

  void toggleStatusFilter(String status) {
    if (!_statusFilters.add(status)) {
      _statusFilters.remove(status);
    }
    _invalidate();
    notifyListeners();
  }

  /// "全部" 状态筛选：清空状态筛选与未分配筛选（对齐 9.5 filter-clear）
  void clearStatusFilters() {
    _statusFilters.clear();
    _onlyUnassigned = false;
    _invalidate();
    notifyListeners();
  }

  void toggleUnassigned() {
    _onlyUnassigned = !_onlyUnassigned;
    _invalidate();
    notifyListeners();
  }

  /// 重置全部筛选条件（增强：一键回到全局视图）
  void clearAllFilters() {
    _searchPlate = '';
    _searchRoute = '';
    _searchId = '';
    _filterRegion = '全部';
    _statusFilters.clear();
    _onlyUnassigned = false;
    _invalidate();
    notifyListeners();
  }

  bool get isFiltering =>
      _filterRegion != '全部' ||
      _statusFilters.isNotEmpty ||
      _onlyUnassigned ||
      _searchPlate.trim().isNotEmpty ||
      _searchRoute.trim().isNotEmpty ||
      _searchId.trim().isNotEmpty;

  List<Vehicle> _computeFiltered() {
    final sp = _searchPlate.trim().toUpperCase();
    final sr = _searchRoute.trim().toUpperCase();
    final si = _searchId.trim().toUpperCase();
    return _vehicles.where((v) {
      final matchPlate = sp.isEmpty ||
          v.plate.toUpperCase().contains(sp) ||
          v.remark.toUpperCase().contains(sp);
      final matchRoute = sr.isEmpty || v.route.toUpperCase().contains(sr);
      final matchId = si.isEmpty || v.idCode.toUpperCase().contains(si);
      final regionOk = _filterRegion == '全部' || v.region == _filterRegion;
      final statusOk =
          _statusFilters.isEmpty || _statusFilters.contains(v.status);
      final unassignedOk = !_onlyUnassigned || v.route == '待分配';
      return matchPlate &&
          matchRoute &&
          matchId &&
          regionOk &&
          statusOk &&
          unassignedOk;
    }).toList();
  }

  List<Vehicle> get filteredVehicles => _filteredCache ??= _computeFiltered();

  // ---------------- 多级树 ----------------
  String _groupFieldName(GroupBy g) {
    switch (g) {
      case GroupBy.route:
        return 'route';
      case GroupBy.model:
        return 'model';
      case GroupBy.company:
        return 'company';
      case GroupBy.region:
        return 'region';
    }
  }

  /// 9.5 computeLevelFields：全部地区时先按地区；主分组；再加一个子分组字段
  List<String> get levelFields {
    final fields = <String>[];
    final groupField = _groupFieldName(_groupBy);
    if (_filterRegion == '全部' && _groupBy != GroupBy.region) {
      fields.add('region');
    }
    if (!fields.contains(groupField)) fields.add(groupField);
    final sub = switch (_groupBy) {
      GroupBy.route => 'model',
      GroupBy.model => 'route',
      GroupBy.company => 'route',
      GroupBy.region => 'company',
    };
    if (!fields.contains(sub)) fields.add(sub);
    return fields;
  }

  String _fieldValue(Vehicle v, String field) {
    switch (field) {
      case 'route':
        if (v.route.isEmpty) return '未知';
        if (v.route == '待分配') return '未分配线路';
        return v.route;
      case 'model':
        return v.model.isEmpty ? '未知' : v.model;
      case 'company':
        return v.company.isEmpty ? '未知' : v.company;
      case 'region':
        return v.region.isEmpty ? '未知' : v.region;
    }
    return '未知';
  }

  void _sortKeys(List<String> keys, Map<String, List<Vehicle>> groups) {
    if (_sortBy == SortBy.name) {
      keys.sort(naturalCompare);
    } else {
      keys.sort((a, b) {
        final c = (groups[b]?.length ?? 0).compareTo(groups[a]?.length ?? 0);
        if (c != 0) return c;
        return naturalCompare(a, b);
      });
    }
  }

  List<TreeEntry> _computeTreeEntries() {
    final entries = <TreeEntry>[];
    final fields = levelFields;
    if (fields.isNotEmpty) {
      _collectEntries(filteredVehicles, fields, 0, const [], entries);
    }
    return entries;
  }

  void _collectEntries(
    List<Vehicle> items,
    List<String> fields,
    int depth,
    List<String> path,
    List<TreeEntry> out,
  ) {
    final field = fields[depth];
    final groups = <String, List<Vehicle>>{};
    for (final v in items) {
      final key = _fieldValue(v, field);
      (groups[key] ??= []).add(v);
    }
    final keys = groups.keys.toList();
    _sortKeys(keys, groups);
    for (final key in keys) {
      final groupItems = groups[key]!;
      final pathArr = [...path, key];
      if (depth + 1 >= fields.length) {
        out.add(TreeEntry.leaf(
          label: key,
          depth: depth,
          vehicles: groupItems,
          total: groupItems.length,
          done: groupItems.where((v) => v.isShot).length,
        ));
      } else {
        final stateKey = pathArr.join('\u0001');
        final expanded = _expanded[stateKey] == true;
        out.add(TreeEntry.branch(
          label: key,
          depth: depth,
          stateKey: stateKey,
          expanded: expanded,
          total: groupItems.length,
          done: groupItems.where((v) => v.isShot).length,
        ));
        if (expanded) {
          _collectEntries(groupItems, fields, depth + 1, pathArr, out);
        }
      }
    }
  }

  List<TreeEntry> get treeEntries => _treeCache ??= _computeTreeEntries();

  List<String> _allStateKeys() {
    final keys = <String>[];
    final fields = levelFields;
    if (fields.isEmpty) return keys;

    void walk(List<Vehicle> items, int depth, List<String> path) {
      final field = fields[depth];
      final groups = <String, List<Vehicle>>{};
      for (final v in items) {
        final key = _fieldValue(v, field);
        (groups[key] ??= []).add(v);
      }
      for (final e in groups.entries) {
        final pathArr = [...path, e.key];
        if (depth + 1 >= fields.length) continue;
        keys.add(pathArr.join('\u0001'));
        walk(e.value, depth + 1, pathArr);
      }
    }

    walk(filteredVehicles, 0, const []);
    return keys;
  }

  void toggleNode(String stateKey) {
    _expanded[stateKey] = !(_expanded[stateKey] ?? false);
    _treeCache = null;
    notifyListeners();
    unawaited(_persistExpanded());
  }

  void expandAll() {
    for (final key in _allStateKeys()) {
      _expanded[key] = true;
    }
    _treeCache = null;
    notifyListeners();
    unawaited(_persistExpanded());
  }

  void collapseAll() {
    _expanded.clear();
    _treeCache = null;
    notifyListeners();
    unawaited(_persistExpanded());
  }

  // ---------------- 导入 / 合并 ----------------
  ImportPreview previewImport({
    required String rawText,
    required String importRegion,
    required String importCompany,
    required String importModel,
  }) {
    final prepared = prepareImport(
      rawText: rawText,
      importRegion: importRegion,
      importCompany: importCompany,
      importModel: importModel,
    );
    return buildImportPreview(
      prepared,
      {for (final v in _vehicles) v.uniqueKey: v.status},
    );
  }

  MergeResult commitImport(PreparedImport prepared) {
    final stats = MergeResult();
    _vehicles = mergeTextImport(_vehicles, prepared.parsed, stats);
    _invalidate();
    notifyListeners();
    unawaited(_persist());
    return stats;
  }

  List<Vehicle> parseJsonBackup(String content) {
    final decoded = jsonDecode(content);
    if (decoded is! List) {
      throw const FormatException('备份文件应为 JSON 数组');
    }
    final out = <Vehicle>[];
    for (final item in decoded) {
      if (item is Map) {
        out.add(Vehicle.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return out;
  }

  MergeResult previewJsonMerge(List<Vehicle> incoming) {
    final stats = MergeResult();
    mergeJsonImport(_vehicles, incoming, stats);
    return stats;
  }

  Future<MergeResult> commitJsonImport(List<Vehicle> incoming) async {
    final stats = MergeResult();
    _vehicles = mergeJsonImport(_vehicles, incoming, stats);
    _invalidate();
    notifyListeners();
    await _persist();
    return stats;
  }

  // ---------------- 备份 ----------------
  Future<Map<String, dynamic>?> _readLatestSnapshot(
    KeyValueStore store,
  ) async {
    final raw = await store.getString(_backupKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List && decoded.isNotEmpty) {
        final last = decoded.last;
        if (last is Map) return Map<String, dynamic>.from(last);
      }
    } catch (_) {
      // ignore corrupt backup
    }
    return null;
  }

  Future<BackupInfo?> latestBackupInfo() async {
    final store = await _getStore();
    final snap = await _readLatestSnapshot(store);
    if (snap == null) return null;
    final t = (snap['t'] as num?)?.toInt() ?? 0;
    final count = (snap['count'] as num?)?.toInt() ?? 0;
    return BackupInfo(DateTime.fromMillisecondsSinceEpoch(t), count);
  }

  Future<MergeResult?> restoreLatestBackup() async {
    final store = await _getStore();
    final snap = await _readLatestSnapshot(store);
    if (snap == null) return null;
    final rawData = snap['data'];
    final backup = <Vehicle>[];
    if (rawData is List) {
      for (final item in rawData) {
        if (item is Map) {
          backup.add(Vehicle.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    final stats = MergeResult();
    _vehicles = mergeBackup(_vehicles, backup, stats);
    _invalidate();
    notifyListeners();
    await _persist();
    return stats;
  }

  // ---------------- 车辆修改 ----------------
  Future<void> updateVehicle(Vehicle updated) async {
    final idx = _vehicles.indexWhere((v) => v.id == updated.id);
    if (idx == -1) return;
    final list = [..._vehicles];
    list[idx] = updated;
    _vehicles = list;
    _invalidate();
    notifyListeners();
    await _persist();
  }

  /// 9.5 删除车辆按唯一键删除（可能命中重复键的多条）
  Future<int> deleteByUniqueKey(String key) async {
    final count = _vehicles.where((v) => v.uniqueKey == key).length;
    _vehicles = _vehicles.where((v) => v.uniqueKey != key).toList();
    _invalidate();
    notifyListeners();
    await _persist();
    return count;
  }

  // ---------------- 一键修复 ----------------
  Future<int> repairData() async {
    final outcome = repairVehicles(_vehicles);
    _vehicles = outcome.vehicles;
    _invalidate();
    notifyListeners();
    await _persist();
    return outcome.fixed;
  }

  // ---------------- 批量清理 ----------------
  Future<int> deleteByModel(String model) async {
    final count = _vehicles.where((v) => v.model == model).length;
    _vehicles = _vehicles.where((v) => v.model != model).toList();
    _invalidate();
    notifyListeners();
    await _persist();
    return count;
  }

  Future<int> deleteByRegion(String region) async {
    final count = _vehicles.where((v) => v.region == region).length;
    _vehicles = _vehicles.where((v) => v.region != region).toList();
    _invalidate();
    notifyListeners();
    await _persist();
    return count;
  }

  Future<int> deleteFiltered() async {
    final keys = filteredVehicles.map((v) => v.uniqueKey).toSet();
    final count = _vehicles.where((v) => keys.contains(v.uniqueKey)).length;
    _vehicles = _vehicles.where((v) => !keys.contains(v.uniqueKey)).toList();
    _invalidate();
    notifyListeners();
    await _persist();
    return count;
  }

  Future<void> clearAll() async {
    _vehicles = [];
    _invalidate();
    notifyListeners();
    await _persist();
  }

  // ---------------- 统计 ----------------
  List<StatRow> aggregateBy(String field) {
    final totals = <String, int>{};
    final done = <String, int>{};
    for (final v in _vehicles) {
      final key = switch (field) {
        'region' => v.region.isEmpty ? '未知' : v.region,
        'status' => v.status.isEmpty ? '未知' : v.status,
        'company' => v.company.isEmpty ? '未知' : v.company,
        'model' => v.model.isEmpty ? '未知' : v.model,
        _ => '未知',
      };
      totals[key] = (totals[key] ?? 0) + 1;
      done[key] = (done[key] ?? 0) + (v.isShot ? 1 : 0);
    }
    final rows = [
      for (final e in totals.entries) StatRow(e.key, e.value, done[e.key] ?? 0),
    ];
    rows.sort((a, b) => b.total.compareTo(a.total));
    return rows;
  }

  // ---------------- 导出 ----------------
  String exportJson({bool filtered = false}) {
    final data = filtered ? filteredVehicles : _vehicles;
    return const JsonEncoder.withIndent('  ')
        .convert(data.map((v) => v.toJson()).toList());
  }
}
