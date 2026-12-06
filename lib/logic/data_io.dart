/// 跨平台数据导出/导入工具
library;

import 'dart:convert';
import 'dart:io' show File;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:share_plus/share_plus.dart';

/// 导出 JSON 字符串到文件
Future<void> exportData(String fileName, String jsonStr) async {
  final isDesktop = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS);

  if (isDesktop) {
    // 桌面端：保存对话框
    final savePath = await FilePicker.platform.saveFile(
      dialogTitle: '导出备份数据',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (savePath != null) {
      await File(savePath).writeAsString(jsonStr, flush: true);
    }
    return;
  }

  // 移动端 / Web：分享面板（Web 会自动回退为浏览器下载）
  final bytes = utf8.encode(jsonStr);
  final xfile = XFile.fromData(
    bytes,
    mimeType: 'application/json',
    name: fileName,
  );
  await Share.shareXFiles([xfile], subject: '牌簿数据备份');
}

/// 导入 JSON 备份文件，返回文件内容字符串
Future<String?> importBackupFile() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['json'],
    withData: true,
  );
  if (result == null || result.files.isEmpty) return null;
  final file = result.files.first;
  if (file.bytes != null) return utf8.decode(file.bytes!);
  if (file.path != null) return await File(file.path!).readAsString();
  return null;
}
