/// 全局状态：车辆列表、筛选、分组、持久化
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/import_parser.dart';
import '../model/vehicle.dart';

enum GroupBy { route, model, company, region }

enum SortBy { name, count }

class VehicleProvider extends ChangeNotifier {
  static const _storageKey = 'busData_v6';

  List<Vehicle> _vehicles = [];
  bool _loaded = false;

  // 导入区
  String importRegion = '';
  String importCompany = '';
  String importModel = '';
  String rawText = '';

  // 搜索
  String searchPlate = '';
  String searchRoute = '';
  String searchId = '';

  // 筛选/分组/排序
  String filterRegion = '全部';
  GroupBy groupBy = GroupBy.route;
  SortBy sortBy = SortBy.name;
  final Set<String> _collapsedGroups = {};

  bool get loaded => _loaded;
  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);
  int get totalCount => _vehicles.length;
  int get shotCount => _vehicles.where((v) => v.isShot).length;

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

  /// 从本地存储加载
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_storageKey);
    if (saved != null && saved.isNotEmpty) {
      try {
        final list = (jsonDecode(saved) as List).cast<Map<String, dynamic>>();
        _vehicles = list.map(Vehicle.fromJson).toList();
      } catch (_) {
        _vehicles = [];
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_vehicles.map((v) => v.toJson()).toList()));
  }

  // ---------- 导入输入 ----------
  void setImportRegion(String v) { importRegion = v; notifyListeners(); }
  void setImportCompany(String v) { importCompany = v; notifyListeners(); }
  void setImportModel(String v) { importModel = v; notifyListeners(); }
  void setRawText(String v) { rawText = v; notifyListeners(); }
  void clearImportInputs() {
    importRegion = ''; importCompany = ''; importModel = ''; rawText = '';
    notifyListeners();
  }

  // ---------- 解析并合并 ----------
  MergeStats parseAndMerge() {
    final result = parseImportText(
      rawText: rawText,
      importRegion: importRegion,
      importCompany: importCompany,
      importModel: importModel,
    );
    final stats = MergeStats();
    if (result.parsed.isNotEmpty) {
      _vehicles = smartMerge(_vehicles, result.parsed, stats);
      clearImportInputs();
      _persist();
      notifyListeners();
    }
    return stats;
  }

  // ---------- 状态流转 ----------
  Future<String?> cycleStatus(String id) async {
    final idx = _vehicles.indexWhere((v) => v.id == id);
    if (idx == -1) return null;
    final v = _vehicles[idx];
    final (next, needAd) = nextStatus(v.status);
    String adInfo = v.adInfo;
    if (needAd) return 'NEED_AD:$next'; // UI 层弹出输入后再调用 applyStatus
    await applyStatus(id, next, adInfo);
    return null;
  }

  Future<void> applyStatus(String id, String status, String adInfo) async {
    _vehicles = [
      for (final v in _vehicles)
        if (v.id == id) v.copyWith(status: status, adInfo: adInfo) else v
    ];
    await _persist();
    notifyListeners();
  }

  // ---------- 搜索/筛选 ----------
  void setSearchPlate(String v) { searchPlate = v.toUpperCase(); notifyListeners(); }
  void setSearchRoute(String v) { searchRoute = v.toUpperCase(); notifyListeners(); }
  void setSearchId(String v) { searchId = v.toUpperCase(); notifyListeners(); }
  void clearSearch() { searchPlate = ''; searchRoute = ''; searchId = ''; notifyListeners(); }
  void setFilterRegion(String v) { filterRegion = v; notifyListeners(); }
  void setGroupBy(GroupBy g) { groupBy = g; notifyListeners(); }
  void setSortBy(SortBy s) { sortBy = s; notifyListeners(); }
  void toggleGroup(String name) {
    if (!_collapsedGroups.add(name)) _collapsedGroups.remove(name);
    notifyListeners();
  }
  bool isCollapsed(String name) => _collapsedGroups.contains(name);

  bool get hasActiveFilter =>
      searchPlate.isNotEmpty || searchRoute.isNotEmpty || searchId.isNotEmpty || filterRegion != '全部';

  List<Vehicle> get filteredVehicles {
    return _vehicles.where((v) {
      final matchPlate = searchPlate.isEmpty ||
          v.plate.contains(searchPlate) ||
          v.remark.contains(searchPlate);
      final matchRoute = searchRoute.isEmpty || v.route.contains(searchRoute);
      final matchId = searchId.isEmpty || v.idCode.contains(searchId);
      final matchRegion =
          filterRegion == '全部' || (v.region.isEmpty ? '未分类地区' : v.region) == filterRegion;
      return matchPlate && matchRoute && matchId && matchRegion;
    }).toList();
  }

  List<GroupData> get groupedData {
    final groups = <String, List<Vehicle>>{};
    for (final v in filteredVehicles) {
      String key = switch (groupBy) {
        GroupBy.route => v.route.isEmpty ? '未知' : (v.route == '待分配' ? '未分配线路' : v.route),
        GroupBy.model => v.model.isEmpty ? '未知' : v.model,
        GroupBy.company => v.company.isEmpty ? '未知' : v.company,
        GroupBy.region => v.region.isEmpty ? '未分类地区' : v.region,
      };
      (groups[key] ??= []).add(v);
    }
    final keys = groups.keys.toList();
    if (sortBy == SortBy.name) {
      keys.sort((a, b) => a.compareTo(b));
    } else {
      keys.sort((a, b) => groups[b]!.length - groups[a]!.length);
    }
    return keys.map((k) => GroupData(k, groups[k]!)).toList();
  }

  // ---------- 数据管理 ----------
  String exportJson() => jsonEncode(_vehicles.map((v) => v.toJson()).toList());

  Future<void> importBackup(String jsonStr) async {
    final list = (jsonDecode(jsonStr) as List).cast<Map<String, dynamic>>();
    _vehicles = list.map(Vehicle.fromJson).toList();
    await _persist();
    notifyListeners();
  }

  Future<int> deleteByModel(String model) async {
    final count = _vehicles.where((v) => v.model == model).length;
    _vehicles = _vehicles.where((v) => v.model != model).toList();
    await _persist(); notifyListeners();
    return count;
  }

  Future<int> deleteByRegion(String region) async {
    final count = _vehicles.where((v) => v.region == region).length;
    _vehicles = _vehicles.where((v) => v.region != region).toList();
    await _persist(); notifyListeners();
    return count;
  }

  Future<int> deleteFiltered() async {
    final ids = filteredVehicles.map((v) => v.id).toSet();
    final count = ids.length;
    _vehicles = _vehicles.where((v) => !ids.contains(v.id)).toList();
    await _persist(); notifyListeners();
    return count;
  }

  Future<void> clearAll() async {
    _vehicles = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    notifyListeners();
  }
}

class GroupData {
  final String name;
  final List<Vehicle> items;
  GroupData(this.name, this.items);

  int get shotCount => items.where((v) => v.isShot).length;
}
