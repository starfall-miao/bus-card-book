import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bus_card_book/model/vehicle.dart';
import 'package:bus_card_book/state/vehicle_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<VehicleProvider> ready() async {
    final p = VehicleProvider();
    await p.load();
    return p;
  }

  test('导入 → 多级树 → 筛选', () async {
    final p = await ready();
    final preview = p.previewImport(
      rawText: '粤A11111 101路 A1234\n粤B22222 202路 B2345\nA3\t粤A33333',
      importRegion: '',
      importCompany: '',
      importModel: '测试车型',
    );
    expect(preview.parsedCount, 3);
    expect(preview.added, 3);
    expect(preview.unassigned, 1);

    final stats = p.commitImport(preview.prepared);
    expect(stats.added, 3);
    expect(p.totalCount, 3);
    expect(p.uniqueRegions, containsAll(['全部', '广州', '深圳']));
    expect(p.unassignedCount, 1);

    // 默认按线路分组 + 全部地区 → 地区 / 线路 / 车型 三级
    expect(p.levelFields, ['region', 'route', 'model']);
    expect(p.treeEntries.where((e) => e.isLeaf), isEmpty); // 默认全部折叠
    p.expandAll();
    expect(p.treeEntries.where((e) => e.isLeaf).length, 3);

    // 切换分组方式会清空展开状态（与 9.5 一致）
    p.setGroupBy(GroupBy.model);
    expect(p.treeEntries.where((e) => e.isLeaf), isEmpty);
    expect(p.levelFields, ['region', 'model', 'route']);
    p.setGroupBy(GroupBy.route);

    // 状态筛选（多选 OR）
    p.toggleStatusFilter('未拍');
    expect(p.filteredVehicles.length, 3);
    p.toggleStatusFilter('已拍原色'); // 未拍 + 已拍原色，仍匹配 3 台
    expect(p.filteredVehicles.length, 3);
    p.toggleStatusFilter('未拍'); // 只保留 已拍原色
    expect(p.filteredVehicles.length, 0);
    p.clearStatusFilters();
    expect(p.filteredVehicles.length, 3);

    // 未分配筛选
    p.toggleUnassigned();
    expect(p.filteredVehicles.length, 1);
    p.toggleUnassigned();
    expect(p.filteredVehicles.length, 3);

    // 地区筛选改变层级字段
    p.setFilterRegion('广州');
    expect(p.filteredVehicles.length, 2);
    expect(p.levelFields, ['route', 'model']);

    // 搜索
    p.setFilterRegion('全部');
    p.setSearchPlate('粤B22');
    expect(p.filteredVehicles.length, 1);
    p.clearAllFilters();
    expect(p.filteredVehicles.length, 3);

    // 标记已拍后按状态筛选
    final first = p.vehicles.first;
    await p.updateVehicle(first.copyWith(status: '已拍原色'));
    p.toggleStatusFilter('已拍原色');
    expect(p.filteredVehicles.length, 1);
  });

  test('名称排序：数字按数值比较', () {
    expect(naturalCompare('10路', '2路') > 0, true);
    expect(naturalCompare('2路', '10路') < 0, true);
    expect(naturalCompare('1路', '1路'), 0);
  });

  test('JSON 导入后持久化，重新加载可恢复', () async {
    final p = await ready();
    final incoming = [
      Vehicle.fromJson({
        'id': 'v1',
        'idCode': 'P1',
        'plate': '粤A55555',
        'route': '5路',
        'model': '测试',
        'company': '广州巴士集团有限公司',
        'region': '广州',
        'remark': '',
        'status': '未拍',
        'adInfo': '',
      }),
    ];
    await p.commitJsonImport(incoming);

    final p2 = VehicleProvider();
    await p2.load();
    expect(p2.totalCount, 1);
    expect(p2.vehicles.first.plate, '粤A55555');
    expect(p2.vehicles.first.uniqueKey, 'P1|广州');
  });

  test('自动备份快照生成，恢复时保留本地较新状态', () async {
    final p = await ready();
    await p.commitJsonImport([
      Vehicle.fromJson({
        'id': 'v1',
        'idCode': 'P1',
        'plate': '粤A55555',
        'route': '5路',
        'model': '测试',
        'company': 'C',
        'region': '广州',
        'remark': '',
        'status': '未拍',
        'adInfo': '',
      }),
    ]);
    final info = await p.latestBackupInfo();
    expect(info, isNotNull);
    expect(info!.count, 1);

    // 本地标记已拍
    await p.updateVehicle(p.vehicles.first.copyWith(status: '已拍原色'));
    final stats = await p.restoreLatestBackup();
    expect(stats, isNotNull);
    expect(stats!.added, 0);
    expect(stats.updated, 1);
    // 备份里是未拍，本地已拍 → 保留本地
    expect(p.vehicles.first.status, '已拍原色');
  });

  test('删除当前筛选与清空全库会同步存储', () async {
    final p = await ready();
    final preview = p.previewImport(
      rawText: '粤A11111 101路 A1234\n粤B22222 202路 B2345',
      importRegion: '',
      importCompany: '',
      importModel: '测试',
    );
    p.commitImport(preview.prepared);
    p.setFilterRegion('广州');
    expect(p.filteredVehicles.length, 1);
    final removed = await p.deleteFiltered();
    expect(removed, 1);
    expect(p.totalCount, 1);
    await p.clearAll();
    expect(p.totalCount, 0);

    final p2 = VehicleProvider();
    await p2.load();
    expect(p2.totalCount, 0);
  });
}
