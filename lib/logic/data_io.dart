/// 跨平台数据导出/导入工具
library;

import 'dart:convert';
import 'dart:io' show File, Platform;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:share_plus/share_plus.dart';

/// 导出 JSON 字符串到文件
///
/// - 桌面端 / Web：使用系统保存对话框（Web 自动变为浏览器下载）
/// - 移动端：唤起系统分享面板，可保存到文件 / 云盘
Future<void> exportData(String fileName, String jsonStr) async {
  final bytes = utf8.encode(jsonStr);

  final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  if (isMobile) {
    final xfile = XFile.fromData(bytes, mimeType: 'application/json', name: fileName);
    await SharePlus.instance.share(
      ShareParams(files: [xfile], subject: '牌簿数据备份'),
    );
    return;
  }

  // 桌面端 / Web：保存对话框（Web 上 file_picker 13 会触发浏览器下载）
  await FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    dialogTitle: '导出备份数据',
    mimeType: 'application/json',
  );
}

/// 导入 JSON 备份文件，返回文件内容字符串
Future<String?> importBackupFile() async {
  final files = await FilePicker.pickFiles(
    dialogTitle: '选择备份文件',
    type: FileType.custom,
    allowedExtensions: ['json'],
  );
  if (files.isEmpty) return null;
  final file = files.first;
  final path = file.path;
  if (path != null) return await File(path).readAsString();
  // Web / 无本地路径：读取字节
  return utf8.decode(await file.readAsBytes());
}
