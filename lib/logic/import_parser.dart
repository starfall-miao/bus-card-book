/// 维基/表格数据解析器 —— 从原 HTML 版本逐条移植
/// 负责：公司字典映射、车型分公司后缀提取、制表符表格解析、自由文本解析、广告识别
library;

import '../model/vehicle.dart';

const Map<String, String> companyDict = {
  '一汽': '广州市一汽巴士有限公司',
  '二汽': '广州市第二巴士有限公司',
  '二巴': '广州市第二巴士有限公司',
  '珍宝': '广州珍宝巴士有限公司',
  '白马': '广州市白马巴士有限公司',
  '新穗': '广州新穗巴士有限公司',
  '马会': '广州马会巴士有限公司',
  '番广': '广州市番广客运有限公司',
  '番禺': '广州市番禺区公共汽车有限公司',
  '南沙交通': '广州南沙交通发展有限公司',
  '南沙巴士': '广州巴士集团南沙巴士有限公司',
  '花都恒通': '广州花都恒通客运发展有限公司',
  '花都公汽': '广州市花都公共汽车有限公司',
  '增城': '广州巴士集团有限公司增城分公司',
  '从化': '广州市从化公共汽车有限公司',
  '顺途': '广州顺途公共汽车有限公司',
  '东部': '深圳东部公交',
  '深巴': '深圳巴士集团',
  '西部': '深圳西部公汽',
  '九巴': '香港九龙巴士(九巴)',
  '城巴': '香港城巴',
  '新福利': '澳门新福利',
  '澳巴': '澳门澳巴',
};

const List<String> branchKeywords = ['一分', '二分', '三分', '四分', '五分', '六分', '电车', '自动'];

const List<String> adKeywords = [
  '广告', '东鹏', '红牛', '百岁山', '车身', '涂装', '广告画', '特饮', '续画',
];

final RegExp _idRegex = RegExp(
  r'[A-Z0-9]{1,3}-[A-Z0-9]{3,5}|[A-Z]{1,2}[0-9]{3,5}|\b[0-9]{4}\b',
  caseSensitive: false,
);
final RegExp _dateRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _plateCn = RegExp(r'粤[A-Z]\s*·?\s*[A-Z0-9]+(?:港|澳)?', caseSensitive: false);
final RegExp _plateM = RegExp(r'\bM[A-Z]\s*[0-9]{2,4}(?:-[0-9]{2,4})?\b', caseSensitive: false);
final RegExp _plateGeneric = RegExp(r'\b[A-Z]{2,3}\s*[0-9]{1,4}\b', caseSensitive: false);
final RegExp _routeExplicit = RegExp(
  r'([A-Z0-9]+路[A-Z]*|高峰专线[0-9]+|高快巴士[0-9]+|e巴士[A-Z0-9]+|M[0-9]+|E[0-9]+|B[0-9]+|K[0-9]+|夜[0-9]+路)',
  caseSensitive: false,
);
final RegExp _routeCol = RegExp(
  r'([A-Z0-9]+路[A-Z]*|高峰专线|高快巴士|e巴士|M[0-9]+|E[0-9]+|B[0-9]+|^[0-9]{1,3}$)',
  caseSensitive: false,
);
final RegExp _suffixOrg = RegExp(r'[一二三四五]分|[^\s]*车队|[^\s]*队|[^\s]*分公司');

/// 一次导入的解析结果
class ParseResult {
  final List<Vehicle> parsed;
  final String model;
  final String company;
  final String region;
  ParseResult(this.parsed, this.model, this.company, this.region);
}

/// 解析粘贴的多行文本
ParseResult parseImportText({
  required String rawText,
  required String importRegion,
  required String importCompany,
  required String importModel,
}) {
  final lines = rawText.split('\n');
  final parsed = <Vehicle>[];

  String finalModel = importModel.trim();
  String finalCompany = importCompany.trim();

  if (companyDict[finalCompany] != null) finalCompany = companyDict[finalCompany]!;

  // 从车型中提取括号内的分公司信息
  final compMatch = RegExp(r'[（(]([^）)]+)[）)]').firstMatch(finalModel);
  if (compMatch != null) {
    final extracted = compMatch.group(1)!.trim();
    finalModel = finalModel.replaceFirst(compMatch.group(0)!, '').trim();
    if (finalCompany.isEmpty) {
      finalCompany = extracted;
    } else if (!finalCompany.contains(extracted)) {
      finalCompany = '$finalCompany $extracted';
    }
  } else {
    for (final kw in branchKeywords) {
      if (finalModel.endsWith(kw)) {
        finalModel = finalModel.replaceFirst(kw, '').trim();
        if (finalCompany.isEmpty) {
          finalCompany = kw;
        } else if (!finalCompany.contains(kw)) {
          finalCompany = '$finalCompany $kw';
        }
        break;
      }
    }
  }

  for (String line in lines) {
    line = line.trim();
    if (line.isEmpty || line.contains('自编号') || line.contains('车牌') || line.contains('资料最后')) {
      continue;
    }

    String plate = '', route = '待分配', idCode = '', remark = '';

    if (line.contains('\t')) {
      final cols = line.split('\t').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      int plateIdx = -1;

      for (int idx = 0; idx < cols.length; idx++) {
        final col = cols[idx];
        if (plateIdx == -1 &&
            (col.contains('粤') ||
                RegExp(r'^[A-Z]{2,3}\s*[0-9]').hasMatch(col) ||
                RegExp(r'^M[A-Z]', caseSensitive: false).hasMatch(col))) {
          plate = col.replaceAll('·', '').toUpperCase();
          plateIdx = idx;
        }
      }

      if (plateIdx != -1) {
        for (int i = plateIdx - 1; i >= 0; i--) {
          final col = cols[i];
          if (idCode.isEmpty && _idRegex.hasMatch(col) && !_dateRe.hasMatch(col)) {
            idCode = col;
          }
        }
        for (int i = plateIdx + 1; i < cols.length; i++) {
          final col = cols[i];
          if (route == '待分配' && col != '现役' && !_dateRe.hasMatch(col)) {
            if (_routeCol.hasMatch(col)) route = col;
          }
          if (i == cols.length - 1 && col != '现役' && col != route) {
            remark = col;
          }
        }
      }
    } else {
      String restStr = line;
      Match? plateMatch = _plateCn.firstMatch(restStr);
      plateMatch ??= _plateM.firstMatch(restStr);
      plateMatch ??= _plateGeneric.firstMatch(restStr);
      if (plateMatch == null) continue;

      plate = plateMatch.group(0)!.replaceAll('·', '').toUpperCase();
      final plateIndex = line.indexOf(plateMatch.group(0)!);
      restStr = restStr.replaceFirst(plateMatch.group(0)!, ' ');

      final idMatch = _idRegex.firstMatch(restStr);
      if (idMatch != null &&
          !idMatch.group(0)!.startsWith('20') &&
          !_dateRe.hasMatch(idMatch.group(0)!)) {
        idCode = idMatch.group(0)!.trim();
        restStr = restStr.replaceFirst(idMatch.group(0)!, ' ');
      }

      final routeMatch = _routeExplicit.firstMatch(restStr);
      if (routeMatch != null) {
        route = routeMatch.group(0)!.trim();
        restStr = restStr.replaceFirst(routeMatch.group(0)!, ' ');
      } else {
        final words = restStr.split(RegExp(r'\s+'));
        for (final w in words) {
          if (RegExp(r'^[0-9]{1,3}$').hasMatch(w)) {
            final numIndex = line.indexOf(w);
            if (numIndex > plateIndex) route = w;
            restStr = restStr.replaceFirst(w, ' ');
            break;
          }
        }
      }

      restStr = restStr.replaceAll(_suffixOrg, ' ');
      remark = restStr
          .replaceAll(RegExp(r'20\d{2}-\d{2}-\d{2}'), '')
          .replaceAll(RegExp(r'20\d{2}\.\d{2}'), '')
          .replaceAll(RegExp(r'现役|退役'), '')
          .replaceAll(RegExp(r'[、,，\s]+'), ' ')
          .trim();
    }

    if (plate.isNotEmpty) {
      parsed.add(Vehicle(
        id: genId(),
        idCode: idCode.isEmpty ? '-' : idCode,
        plate: plate,
        route: route,
        model: finalModel.isEmpty ? '未分类车型' : finalModel,
        company: finalCompany.isEmpty ? '未知公司' : finalCompany,
        region: importRegion.isEmpty ? '未分类地区' : importRegion,
        remark: remark,
        status: statusList.first,
        adInfo: '',
      ));
    }
  }

  return ParseResult(parsed, finalModel, finalCompany, importRegion);
}

/// 智能合并统计
class MergeStats {
  int added = 0;
  int updated = 0;
  int reset = 0;
}

/// 将解析结果智能合并到现有列表，返回新列表与统计
List<Vehicle> smartMerge(List<Vehicle> existing, List<Vehicle> incoming, MergeStats stats) {
  final map = <String, Vehicle>{for (final v in existing) v.plate: v};

  for (final p in incoming) {
    final old = map[p.plate];
    if (old == null) {
      map[p.plate] = p;
      stats.added++;
    } else {
      String newStatus = old.status;
      String newAdInfo = old.adInfo;
      // 判定新数据是否含广告：解析出的 remark 里带广告关键词/年份
      final pHasAd =
          p.remark.isNotEmpty && (adKeywords.any((k) => p.remark.contains(k)) || RegExp(r'202[0-9]').hasMatch(p.remark));

      if (!pHasAd) {
        newAdInfo = '';
        if (old.status == '已拍广告') {
          newStatus = statusList.first;
          stats.reset++;
        }
      } else {
        if (old.status == '已拍原色') {
          newStatus = statusList.first;
          stats.reset++;
        }
        newAdInfo = p.remark;
      }

      map[p.plate] = p.copyWith(id: old.id, status: newStatus, adInfo: newAdInfo);

      final infoChanged = old.route != p.route ||
          old.remark != p.remark ||
          old.company != p.company ||
          old.model != p.model;
      if (infoChanged || newStatus != old.status) stats.updated++;
    }
  }
  return map.values.toList();
}
