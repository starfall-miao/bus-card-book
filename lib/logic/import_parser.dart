/// 数据解析 / 合并 / 修复 —— 逐条移植「车迷牌簿 V9.5」
library;

import '../model/vehicle.dart';
import 'company_data.dart';

final RegExp _idRegex = RegExp(
  r'[A-Z0-9]{1,3}-[A-Z0-9]{3,5}|[A-Z]{1,2}[0-9]{3,5}|\b[0-9]{4}\b',
  caseSensitive: false,
);
final RegExp _plateRegex =
    RegExp(r'([粤][A-Z][·]?[A-Z0-9]{4,6}(?:港|澳)?)', caseSensitive: false);
final RegExp _plateLoose = RegExp(r'([粤][A-Z][·]?)', caseSensitive: false);
final RegExp _dateRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
// 自由文本里的线路：123路 / M1 / E2 / B3 / 夜5路
final RegExp _freeRouteRe = RegExp(
  r'([A-Z0-9]+路[A-Z]*|M[0-9]+|E[0-9]+|B[0-9]+|夜[0-9]+路)',
  caseSensitive: false,
);
final RegExp _cjkRe = RegExp('[\u4e00-\u9fff]');
final RegExp _idCandidateRe = RegExp(r'^[A-Z0-9]{2,8}$', caseSensitive: false);
final RegExp _splitPunctRe = RegExp(r'[、,，\s]+');
final RegExp _bracketCompanyRe = RegExp(r'[（(]([^）)]+)[）)]');
final RegExp _codeOnlyRe = RegExp(r'^[0-9]{1,3}$');

/// 未能解析出车牌的行
class SkippedLine {
  final int line;
  final String text;
  const SkippedLine(this.line, this.text);
}

/// parseRawText 的结果
class ParsedText {
  final List<Vehicle> parsed;
  final List<SkippedLine> skipped;
  const ParsedText(this.parsed, this.skipped);
}

/// 解析粘贴的原始文本（支持制表符表格与自由文本，规则与 9.5 完全一致）
ParsedText parseRawText(
  String rawText,
  String finalModel,
  String finalCompany,
  String finalRegion,
) {
  final parsed = <Vehicle>[];
  final skipped = <SkippedLine>[];
  final lines = rawText.split('\n');

  for (var idx = 0; idx < lines.length; idx++) {
    final line = lines[idx].trim();
    if (line.isEmpty || line.contains('自编号') || line.contains('车牌')) {
      continue;
    }

    var plate = '';
    var route = '待分配';
    var idCode = '';
    var remark = '';

    if (line.contains('\t')) {
      final cols = line
          .split('\t')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final plateIdx = cols.indexWhere((c) => _plateRegex.hasMatch(c));
      if (plateIdx != -1) {
        plate = normalizePlate(cols[plateIdx]);
        var idIdx = -1;
        for (var i = plateIdx - 1; i >= 0; i--) {
          if (idCode.isEmpty &&
              _idRegex.hasMatch(cols[i]) &&
              !_dateRe.hasMatch(cols[i])) {
            idCode = cols[i];
            idIdx = i;
          }
        }
        // 策略：① 结构化线路(123路/M1/E2/B3)优先；② 剩余列里 CJK 列当线路名；
        //       ③ 纯数字/字母列当自编号候选（尤其自编在车牌右侧时）；④ 其余进备注。
        final plainCols = <String>[];
        for (var i = plateIdx + 1; i < cols.length; i++) {
          final c = cols[i];
          if (c == '现役' || i == idIdx) continue;
          if (isStructuredRoute(c)) {
            if (route == '待分配') route = c;
          } else {
            plainCols.add(c);
          }
        }
        if (route == '待分配') {
          final cjkIdx = plainCols.indexWhere(
            (c) => _cjkRe.hasMatch(c) && !isCompanyText(c) && !isRemarkText(c),
          );
          if (cjkIdx != -1) {
            route = plainCols[cjkIdx];
            plainCols.removeAt(cjkIdx);
          }
        }
        if (idCode.isEmpty && plainCols.isNotEmpty) {
          final idIdx2 =
              plainCols.indexWhere((c) => _idCandidateRe.hasMatch(c));
          if (idIdx2 != -1) {
            idCode = plainCols[idIdx2];
            plainCols.removeAt(idIdx2);
          }
        }
        if (plainCols.isNotEmpty) remark = plainCols.join('、');
      }
    } else {
      var restStr = line;
      var pm = _plateRegex.firstMatch(restStr);
      if (pm == null) {
        pm = _plateLoose.firstMatch(restStr);
        if (pm == null) {
          skipped.add(SkippedLine(idx + 1, line));
          continue;
        }
      }
      final pmText = pm.group(0)!;
      plate = normalizePlate(pmText);
      restStr = restStr.replaceFirst(pmText, ' ');

      final im = _idRegex.firstMatch(restStr);
      // 修复：M123/E45/B7 这类是线路不是自编号，不能抓成 idCode
      if (im != null &&
          !im.group(0)!.startsWith('20') &&
          !isStructuredRoute(im.group(0)!)) {
        idCode = im.group(0)!.trim();
        restStr = restStr.replaceFirst(im.group(0)!, ' ');
      }

      final rm = _freeRouteRe.firstMatch(restStr);
      if (rm != null) {
        route = rm.group(0)!.trim();
        restStr = restStr.replaceFirst(rm.group(0)!, ' ');
      } else {
        final words = restStr.split(RegExp(r'\s+'));
        for (final w in words) {
          if (_codeOnlyRe.hasMatch(w)) {
            route = w;
            restStr = restStr.replaceFirst(w, ' ');
            break;
          }
        }
      }

      final rawRemain = restStr.replaceAll(_splitPunctRe, ' ').trim();
      if (route == '待分配' &&
          rawRemain.isNotEmpty &&
          !isCompanyText(rawRemain) &&
          !isRemarkText(rawRemain) &&
          rawRemain.length <= 12 &&
          !RegExp(r'[，,。.！!？?]').hasMatch(rawRemain)) {
        route = rawRemain;
        remark = '';
      } else {
        remark = rawRemain;
      }
    }

    if (plate.isEmpty) {
      skipped.add(SkippedLine(idx + 1, line));
      continue;
    }

    // 按车牌字母自动识别城市/地区（用户未指定地区时生效）
    var region = finalRegion.isEmpty ? '未分类' : finalRegion;
    if (finalRegion.isEmpty || finalRegion == '未分类') {
      final fromPlate = regionFromPlate(plate);
      if (fromPlate.isNotEmpty) region = fromPlate;
    }

    parsed.add(Vehicle(
      id: genId(),
      idCode: idCode.isEmpty ? '-' : idCode,
      plate: plate,
      route: route,
      model: finalModel.isEmpty ? '未分类' : finalModel,
      company: finalCompany.isEmpty ? '未知公司' : finalCompany,
      region: region,
      remark: remark,
      status: statusList.first,
      adInfo: '',
    ));
  }

  return ParsedText(parsed, skipped);
}

/// 一次导入的预处理结果（车型/公司输入已处理 + 解析结果）
class PreparedImport {
  final List<Vehicle> parsed;
  final List<SkippedLine> skipped;
  final String model;
  final String company;
  final String region;

  const PreparedImport({
    required this.parsed,
    required this.skipped,
    required this.model,
    required this.company,
    required this.region,
  });
}

/// 导入前的统一处理：车型括号里的公司补进公司字段 → 公司名映射 → 解析
PreparedImport prepareImport({
  required String rawText,
  required String importRegion,
  required String importCompany,
  required String importModel,
}) {
  var finalModel = importModel.trim();
  var finalCompany = importCompany.trim();
  final region = importRegion.trim();

  final compMatch = _bracketCompanyRe.firstMatch(finalModel);
  if (compMatch != null) {
    final extracted = compMatch.group(1)!.trim();
    finalModel = finalModel.replaceFirst(compMatch.group(0)!, '').trim();
    if (finalCompany.isEmpty) {
      finalCompany = extracted;
    } else if (!finalCompany.contains(extracted)) {
      finalCompany = '$finalCompany $extracted';
    }
  }
  finalCompany = mapCompany(finalCompany);

  final text = parseRawText(rawText, finalModel, finalCompany, region);
  return PreparedImport(
    parsed: text.parsed,
    skipped: text.skipped,
    model: finalModel,
    company: finalCompany,
    region: region,
  );
}

/// 预览行：准备写入的车辆 + 新增/更新标记
class ImportRow {
  final Vehicle vehicle;
  final bool isNew;
  const ImportRow(this.vehicle, this.isNew);
}

/// 导入预览（与真正合并共用同一套解析结果）
class ImportPreview {
  final PreparedImport prepared;
  final List<ImportRow> rows;
  final int added;
  final int updated;
  final int statusKept;
  final int unassigned;

  const ImportPreview({
    required this.prepared,
    required this.rows,
    required this.added,
    required this.updated,
    required this.statusKept,
    required this.unassigned,
  });

  int get parsedCount => prepared.parsed.length;
  int get skippedCount => prepared.skipped.length;
}

ImportPreview buildImportPreview(
  PreparedImport prepared,
  Map<String, String> existingStatusByKey,
) {
  var added = 0;
  var updated = 0;
  var statusKept = 0;
  var unassigned = 0;
  final rows = <ImportRow>[];
  for (final v in prepared.parsed) {
    final existingStatus = existingStatusByKey[v.uniqueKey];
    final isNew = existingStatus == null;
    if (isNew) {
      added++;
    } else {
      updated++;
      if (existingStatus != '未拍') statusKept++;
    }
    if (v.route == '待分配') unassigned++;
    rows.add(ImportRow(v, isNew));
  }
  return ImportPreview(
    prepared: prepared,
    rows: rows,
    added: added,
    updated: updated,
    statusKept: statusKept,
    unassigned: unassigned,
  );
}

/// 合并统计
class MergeResult {
  int added = 0;
  int updated = 0;
  int statusKept = 0;
}

/// 文本导入合并：按唯一键合并，保留原拍摄进度与广告内容
List<Vehicle> mergeTextImport(
  List<Vehicle> existing,
  List<Vehicle> incoming,
  MergeResult stats,
) {
  final map = <String, Vehicle>{for (final v in existing) v.uniqueKey: v};
  for (final p in incoming) {
    final key = p.uniqueKey;
    final old = map[key];
    if (old == null) {
      map[key] = p;
      stats.added++;
    } else {
      if (old.status != '未拍') stats.statusKept++;
      map[key] = p.copyWith(
        id: old.id,
        status: old.status,
        adInfo: old.adInfo,
        remark: p.remark.isEmpty ? old.remark : p.remark,
      );
      stats.updated++;
    }
  }
  return map.values.toList();
}

/// JSON 导入合并：若本地已拍摄、导入的是未拍，则保留本地进度
List<Vehicle> mergeJsonImport(
  List<Vehicle> existing,
  List<Vehicle> incoming,
  MergeResult stats,
) {
  final map = <String, Vehicle>{for (final v in existing) v.uniqueKey: v};
  for (final v in incoming) {
    final key = v.uniqueKey;
    final old = map[key];
    if (old == null) {
      map[key] = v;
      stats.added++;
    } else {
      if (old.status != '未拍' && v.status == '未拍') {
        stats.statusKept++;
        map[key] = v.copyWith(
          id: old.id,
          status: old.status,
          adInfo: old.adInfo.isNotEmpty ? old.adInfo : v.adInfo,
          remark: v.remark.isNotEmpty ? v.remark : old.remark,
        );
      } else {
        map[key] = v.copyWith(id: old.id);
      }
      stats.updated++;
    }
  }
  return map.values.toList();
}

/// 自动备份恢复合并：本地未拍而备份已拍时取备份的记录，其余保留本地
List<Vehicle> mergeBackup(
  List<Vehicle> existing,
  List<Vehicle> backup,
  MergeResult stats,
) {
  final map = <String, Vehicle>{for (final v in existing) v.uniqueKey: v};
  for (final v in backup) {
    final key = v.uniqueKey;
    final old = map[key];
    if (old == null) {
      map[key] = v;
      stats.added++;
    } else {
      if (old.status == '未拍' && v.status != '未拍') {
        map[key] = v.copyWith(id: old.id);
      } else {
        map[key] = old;
      }
      stats.updated++;
    }
  }
  return map.values.toList();
}

/// 一键修复历史数据的结果
class RepairOutcome {
  final List<Vehicle> vehicles;
  final int fixed;
  const RepairOutcome(this.vehicles, this.fixed);
}

/// 一键修复：剥离车型括号里的公司、映射公司名、补默认值
RepairOutcome repairVehicles(List<Vehicle> source) {
  var fixedCount = 0;
  final out = <Vehicle>[];
  for (final v in source) {
    var changed = false;
    var newModel = v.model;
    var newCompany = v.company;

    final compMatch = _bracketCompanyRe.firstMatch(newModel);
    if (compMatch != null) {
      final extracted = compMatch.group(1)!.trim();
      newModel = newModel.replaceFirst(compMatch.group(0)!, '').trim();
      if (newCompany.isEmpty ||
          newCompany == '未知' ||
          newCompany == '未知公司') {
        newCompany = extracted;
      } else if (!newCompany.contains(extracted)) {
        newCompany = '$newCompany $extracted';
      }
      changed = true;
    }

    newCompany = newCompany.replaceAll(RegExp(r'[（(].*?[）)]'), '').trim();
    final mapped = mapCompany(newCompany);
    if (mapped.isNotEmpty && mapped != newCompany) {
      newCompany = mapped;
      changed = true;
    }
    if (newCompany.isEmpty) {
      newCompany = '未知公司';
      changed = true;
    }

    if (changed) fixedCount++;
    out.add(v.copyWith(
      model: newModel.isEmpty ? '未分类' : newModel,
      company: newCompany,
    ));
  }
  return RepairOutcome(out, fixedCount);
}
