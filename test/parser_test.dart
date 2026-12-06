import 'package:flutter_test/flutter_test.dart';

import 'package:bus_card_book/logic/import_parser.dart';
import 'package:bus_card_book/model/vehicle.dart';

void main() {
  group('parseImportText 自由文本', () {
    test('解析「车牌 线路 自编号」格式', () {
      final r = parseImportText(
        rawText: '粤A12345 101路 A1234',
        importRegion: '广州',
        importCompany: '一汽',
        importModel: '比亚迪K9',
      );
      expect(r.parsed, isNotEmpty);
      final v = r.parsed.first;
      expect(v.plate, '粤A12345');
      expect(v.route, '101路');
      expect(v.idCode, 'A1234');
      // 公司字典：一汽 → 全称
      expect(v.company, '广州市一汽巴士有限公司');
      expect(v.region, '广州');
      expect(v.model, '比亚迪K9');
      expect(v.status, '未拍');
    });

    test('车型括号后缀提取到公司', () {
      final r = parseImportText(
        rawText: '粤B88888 22路 B0001',
        importRegion: '广州',
        importCompany: '',
        importModel: '金龙XMQ6113(三分)',
      );
      expect(r.model, '金龙XMQ6113');
      expect(r.company, contains('三分'));
    });

    test('无有效车牌的行被跳过', () {
      final r = parseImportText(
        rawText: '这是一行没有车牌的说明文字',
        importRegion: '',
        importCompany: '',
        importModel: '',
      );
      expect(r.parsed, isEmpty);
    });
  });

  group('parseImportText 制表符表格', () {
    test('解析制表符分隔的表格行', () {
      final line = ['A1234', '粤A12345', '101路', '现役'].join('\t');
      final r = parseImportText(
        rawText: line,
        importRegion: '广州',
        importCompany: '番广',
        importModel: '宇通ZK6125',
      );
      expect(r.parsed, isNotEmpty);
      final v = r.parsed.first;
      expect(v.plate, '粤A12345');
      expect(v.route, '101路');
      expect(v.idCode, 'A1234');
    });
  });

  group('smartMerge 智能合并', () {
    test('新车牌计为新增', () {
      final existing = <Vehicle>[];
      final incoming = [
        const Vehicle(
          id: '1', idCode: '-', plate: '粤A11111', route: '1路',
          model: '', company: '', region: '', remark: '', status: '未拍', adInfo: '',
        ),
      ];
      final stats = MergeStats();
      final result = smartMerge(existing, incoming, stats);
      expect(stats.added, 1);
      expect(result.length, 1);
    });

    test('已拍广告的车被无广告新数据重置为未拍', () {
      final existing = [
        const Vehicle(
          id: '1', idCode: '-', plate: '粤A11111', route: '1路',
          model: '', company: '', region: '', remark: '',
          status: '已拍广告', adInfo: '旧广告',
        ),
      ];
      // 新数据 remark 无广告关键词 → 视为无广告
      final incoming = [
        const Vehicle(
          id: '2', idCode: '-', plate: '粤A11111', route: '1路',
          model: '', company: '', region: '', remark: '正常运营',
          status: '未拍', adInfo: '',
        ),
      ];
      final stats = MergeStats();
      final result = smartMerge(existing, incoming, stats);
      expect(stats.reset, 1);
      expect(result.first.status, '未拍');
      expect(result.first.adInfo, '');
      // 保留原 id
      expect(result.first.id, '1');
    });

    test('已拍原色的车遇到广告新数据被重置并写入广告', () {
      final existing = [
        const Vehicle(
          id: '1', idCode: '-', plate: '粤A22222', route: '2路',
          model: '', company: '', region: '', remark: '',
          status: '已拍原色', adInfo: '',
        ),
      ];
      final incoming = [
        const Vehicle(
          id: '3', idCode: '-', plate: '粤A22222', route: '2路',
          model: '', company: '', region: '', remark: '东鹏特饮车身广告',
          status: '未拍', adInfo: '',
        ),
      ];
      final stats = MergeStats();
      final result = smartMerge(existing, incoming, stats);
      expect(stats.reset, 1);
      expect(result.first.status, '未拍');
      expect(result.first.adInfo, '东鹏特饮车身广告');
    });
  });

  group('状态机', () {
    test('状态按顺序循环流转', () {
      expect(nextStatus('未拍'), ('已拍原色', false));
      expect(nextStatus('已拍原色'), ('已拍广告', true));
      expect(nextStatus('已拍广告'), ('待重拍', false));
      expect(nextStatus('待重拍'), ('未拍', false));
    });

    test('Vehicle JSON 序列化往返', () {
      final v = Vehicle.fromJson({
        'id': 'x', 'idCode': 'A1', 'plate': '粤A1', 'route': '1路',
        'model': 'M', 'company': 'C', 'region': 'R', 'remark': 'note',
        'status': '已拍原色', 'adInfo': '',
      });
      final json = v.toJson();
      expect(json['plate'], '粤A1');
      expect(json['status'], '已拍原色');
      final v2 = Vehicle.fromJson(json);
      expect(v2.plate, v.plate);
      expect(v2.status, v.status);
    });
  });
}
