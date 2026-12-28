import 'package:flutter_test/flutter_test.dart';

import 'package:bus_card_book/logic/company_data.dart';
import 'package:bus_card_book/logic/import_parser.dart';
import 'package:bus_card_book/model/vehicle.dart';

Vehicle _mk({
  String id = '1',
  String idCode = 'A1',
  String plate = '粤A11111',
  String route = '101路',
  String model = '测试车型',
  String company = '广州巴士集团有限公司',
  String region = '广州',
  String remark = '',
  String status = '未拍',
  String adInfo = '',
}) {
  return Vehicle(
    id: id,
    idCode: idCode,
    plate: plate,
    route: route,
    model: model,
    company: company,
    region: region,
    remark: remark,
    status: status,
    adInfo: adInfo,
  );
}

void main() {
  group('9.5 数据工具', () {
    test('车牌识别地区', () {
      expect(regionFromPlate('粤A08533D'), '广州');
      expect(regionFromPlate('粤B·33141D'), '深圳');
      expect(regionFromPlate('粤E12345'), '佛山');
      expect(regionFromPlate('未知'), '');
    });

    test('车牌规范化：去场内、中点、空格、大写', () {
      expect(normalizePlate('场内 粤B·33141D'), '粤B33141D');
      expect(normalizePlate('粤a 12345'), '粤A12345');
    });

    test('公司字典：完整名优先，避免子串误映射', () {
      expect(mapCompany('一汽'), '广州市一汽巴士有限公司');
      expect(mapCompany('广州一汽'), '广州市一汽巴士有限公司');
      // 9.5 原逻辑会把完整名"深圳巴士集团"误映射成广州巴士集团，这里保护
      expect(mapCompany('深圳巴士集团'), '深圳巴士集团');
      expect(mapCompany('广州巴士集团一分公司'), '广州巴士集团一分公司');
    });
  });

  group('parseRawText 自由文本', () {
    test('解析「车牌 线路 自编号」并映射公司与地区', () {
      final prep = prepareImport(
        rawText: '粤A12345 101路 A1234',
        importRegion: '',
        importCompany: '一汽',
        importModel: '比亚迪K9',
      );
      expect(prep.parsed, hasLength(1));
      final v = prep.parsed.first;
      expect(v.plate, '粤A12345');
      expect(v.route, '101路');
      expect(v.idCode, 'A1234');
      expect(v.company, '广州市一汽巴士有限公司');
      expect(v.region, '广州'); // 未指定地区 → 由车牌字母推导
      expect(v.model, '比亚迪K9');
      expect(v.status, '未拍');
    });

    test('车型括号后缀提取到公司', () {
      final prep = prepareImport(
        rawText: '粤B88888 22路 B0001',
        importRegion: '广州',
        importCompany: '',
        importModel: '金龙XMQ6113(三分)',
      );
      expect(prep.model, '金龙XMQ6113');
      expect(prep.parsed.first.model, '金龙XMQ6113');
      expect(prep.company, '三分');
    });

    test('显式指定地区不被车牌覆盖', () {
      final prep = prepareImport(
        rawText: '粤A12345 101路 A1234',
        importRegion: '佛山',
        importCompany: '',
        importModel: '',
      );
      expect(prep.parsed.first.region, '佛山');
    });

    test('M123 等结构化线路不会被误抓成自编号', () {
      final prep = prepareImport(
        rawText: '粤A12345 M123',
        importRegion: '',
        importCompany: '',
        importModel: '',
      );
      final v = prep.parsed.first;
      expect(v.idCode, '-');
      expect(v.route, 'M123');
    });

    test('缺车牌的行进入 skipped，并在行号上可追溯', () {
      final prep = prepareImport(
        rawText: '这是无效的一行文字\n粤A12345 101路 A1234',
        importRegion: '',
        importCompany: '',
        importModel: '',
      );
      expect(prep.parsed, hasLength(1));
      expect(prep.skipped, hasLength(1));
      expect(prep.skipped.first.line, 1);
      expect(prep.skipped.first.text, '这是无效的一行文字');
    });
  });

  group('parseRawText 制表符表格', () {
    test('自编 + 车牌 + 线路 + 现役', () {
      final line = ['A1234', '粤A12345', '101路', '现役'].join('\t');
      final prep = prepareImport(
        rawText: line,
        importRegion: '广州',
        importCompany: '番广',
        importModel: '宇通ZK6125',
      );
      final v = prep.parsed.first;
      expect(v.plate, '粤A12345');
      expect(v.route, '101路');
      expect(v.idCode, 'A1234');
      expect(v.company, '广州市番广客运有限公司');
    });

    test('自编在车牌右侧也能识别', () {
      final line = ['粤A12345', 'W0578', '101路'].join('\t');
      final prep = prepareImport(
        rawText: line,
        importRegion: '',
        importCompany: '',
        importModel: '',
      );
      final v = prep.parsed.first;
      expect(v.idCode, 'W0578');
      expect(v.route, '101路');
    });

    test('中文线路名（机场快线）作为线路而非备注', () {
      final line = ['粤A12345', '机场快线'].join('\t');
      final prep = prepareImport(
        rawText: line,
        importRegion: '',
        importCompany: '',
        importModel: '',
      );
      expect(prep.parsed.first.route, '机场快线');
    });
  });

  group('唯一键与合并', () {
    test('唯一键 = 自编号（没有则车牌）+ 地区', () {
      expect(_mk(idCode: 'A1', region: '广州').uniqueKey, 'A1|广州');
      expect(_mk(idCode: '-', plate: '粤A12345', region: '未分类').uniqueKey,
          '粤A12345|');
    });

    test('文本导入保留原状态/广告，备注回退旧值', () {
      final existing = [
        _mk(
          status: '已拍原色',
          adInfo: '旧广告',
          remark: '旧备注',
          plate: '粤A11111',
          route: '101路',
        ),
      ];
      final incoming = [
        _mk(
          id: 'new-id',
          plate: '粤A11111',
          route: '101路',
          remark: '',
          status: '未拍',
        ),
      ];
      final stats = MergeResult();
      final merged = mergeTextImport(existing, incoming, stats);
      expect(stats.updated, 1);
      expect(stats.added, 0);
      expect(stats.statusKept, 1);
      final v = merged.first;
      expect(v.id, '1'); // 保留原 id
      expect(v.status, '已拍原色');
      expect(v.adInfo, '旧广告');
      expect(v.remark, '旧备注');
    });

    test('同自编号不同地区不会误合并', () {
      final existing = [_mk(idCode: 'A1', region: '广州', plate: '粤A11111')];
      final incoming = [
        _mk(idCode: 'A1', region: '深圳', plate: '粤B22222', route: '2路'),
      ];
      final stats = MergeResult();
      final merged = mergeTextImport(existing, incoming, stats);
      expect(stats.added, 1);
      expect(stats.updated, 0);
      expect(merged, hasLength(2));
    });

    test('JSON 导入：本地已拍时保留本地进度与广告', () {
      final existing = [
        _mk(status: '已拍原色', adInfo: '本地广告', remark: '本地备注'),
      ];
      final incoming = [
        _mk(
          id: 'imported',
          status: '未拍',
          adInfo: '',
          remark: '导入备注',
          plate: '粤A99999',
        ),
      ];
      final stats = MergeResult();
      final merged = mergeJsonImport(existing, incoming, stats);
      expect(stats.updated, 1);
      expect(stats.statusKept, 1);
      final v = merged.first;
      expect(v.status, '已拍原色');
      expect(v.adInfo, '本地广告');
      expect(v.plate, '粤A99999'); // 其余字段以导入为准
      expect(v.remark, '导入备注');
    });

    test('JSON 导入：本地未拍时采用导入的已拍状态', () {
      final existing = [_mk(status: '未拍')];
      final incoming = [_mk(id: 'i', status: '已拍广告', adInfo: '新广告')];
      final stats = MergeResult();
      final merged = mergeJsonImport(existing, incoming, stats);
      expect(stats.statusKept, 0);
      expect(merged.first.status, '已拍广告');
      expect(merged.first.adInfo, '新广告');
    });

    test('自动备份恢复：本地未拍而备份已拍时采用备份', () {
      final existing = [_mk(status: '未拍')];
      final backup = [_mk(id: 'old', status: '已拍原色')];
      final stats = MergeResult();
      final merged = mergeBackup(existing, backup, stats);
      expect(stats.added, 0);
      expect(stats.updated, 1);
      expect(merged.first.status, '已拍原色');
      expect(merged.first.id, '1');
    });
  });

  group('一键修复', () {
    test('剥离车型括号并映射公司', () {
      final source = [
        _mk(model: '金龙XMQ6113(三分)', company: '', id: '1'),
        _mk(model: '比亚迪K9', company: '一汽', id: '2'),
      ];
      final out = repairVehicles(source);
      expect(out.fixed, greaterThanOrEqualTo(1));
      expect(out.vehicles[0].model, '金龙XMQ6113');
      expect(out.vehicles[0].company, '三分');
      expect(out.vehicles[1].company, '广州市一汽巴士有限公司');
      expect(out.vehicles[1].model, '比亚迪K9');
    });
  });

  group('Vehicle JSON', () {
    test('序列化往返与状态校验', () {
      final v = Vehicle.fromJson({
        'id': 'x',
        'idCode': 'A1',
        'plate': '粤A12345',
        'route': '101路',
        'model': 'M',
        'company': 'C',
        'region': '广州',
        'remark': 'note',
        'status': '已拍原色',
        'adInfo': '',
      });
      expect(v.status, '已拍原色');
      final v2 = Vehicle.fromJson(v.toJson());
      expect(v2.plate, v.plate);
      expect(v2.status, v.status);
      expect(v2.uniqueKey, 'A1|广州');

      final bad = Vehicle.fromJson({'status': '不存在的状态'});
      expect(bad.status, '未拍');
      expect(bad.route, '待分配');
      expect(bad.company, '未知公司');
    });
  });
}
