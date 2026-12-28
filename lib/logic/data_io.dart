/// 跨平台数据导出/导入工具（CSV / JSON / 文件选择）
library;

import 'dart:convert';
import 'dart:io' show File, Platform;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:share_plus/share_plus.dart';

import '../model/vehicle.dart';

/// 导出文本文件
///
/// - 桌面端 / Web：系统保存对话框（Web 触发浏览器下载）
/// - 移动端：系统分享面板，可保存到文件 / 云盘
Future<void> saveTextFile({
  required String fileName,
  required String content,
  String mimeType = 'application/json',
}) async {
  final bytes = utf8.encode(content);
  final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  if (isMobile) {
    final xfile =
        XFile.fromData(bytes, mimeType: mimeType, name: fileName);
    await SharePlus.instance.share(
      ShareParams(files: [xfile], subject: '牌簿数据导出'),
    );
    return;
  }
  await FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    dialogTitle: '导出文件',
    mimeType: mimeType,
  );
}

/// 选择并读取一个 JSON 文件，返回其文本内容
Future<String?> pickJsonFile() async {
  final files = await FilePicker.pickFiles(
    dialogTitle: '选择 JSON 备份文件',
    type: FileType.custom,
    allowedExtensions: ['json'],
  );
  if (files.isEmpty) return null;
  final file = files.first;
  final path = file.path;
  if (path != null) return await File(path).readAsString();
  // Web / 无本地路径：直接读字节
  return utf8.decode(await file.readAsBytes());
}

String _csvCell(String s) {
  if (s.contains('"') || s.contains(',') || s.contains('\n')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

/// 生成 UTF-8 BOM 开头的 CSV（Excel / WPS 可直接打开）
String buildCsv(List<Vehicle> vehicles) {
  const header = ['自编', '车牌', '线路', '车型', '公司', '地区', '状态', '广告/备注'];
  final rows = vehicles.map((v) {
    final adOrRemark = v.adInfo.isNotEmpty ? v.adInfo : v.remark;
    return [
      v.idCode,
      v.plate,
      v.route,
      v.model,
      v.company,
      v.region,
      v.status,
      adOrRemark,
    ].map(_csvCell).join(',');
  });
  return '\ufeff${header.join(',')}\n${rows.join('\n')}';
}
