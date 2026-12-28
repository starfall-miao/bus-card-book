import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../logic/data_io.dart';
import '../state/vehicle_provider.dart';
import 'app_dialogs.dart';
import 'stats_sheet.dart';
import 'theme.dart';

class DataDrawer extends StatelessWidget {
  const DataDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<VehicleProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      width: 340,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    scheme.primary,
                    scheme.primary.withValues(alpha: 0.72),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.directions_bus_filled, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        '车迷牌簿',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${p.totalCount} 台车 · 已拍 ${p.shotCount} 台 · 待分配 ${p.unassignedCount}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '数据本地存储 · 与 Web 版 V9.5 互通',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            _sectionTitle(context, '外部资源'),
            _tile(
              context,
              icon: Icons.open_in_new,
              title: '广州交通维基',
              subtitle: 'ctwiki.top',
              tint: Colors.blue,
              onTap: () => _openUrl(context, 'https://ctwiki.top'),
            ),
            _tile(
              context,
              icon: Icons.open_in_new,
              title: '深圳交通百科',
              subtitle: 'sztranswiki.top',
              tint: Colors.blue,
              onTap: () => _openUrl(context, 'https://sztranswiki.top'),
            ),
            const SizedBox(height: 4),
            _sectionTitle(context, '数据管理'),
            _tile(
              context,
              icon: Icons.bar_chart_rounded,
              title: '统计概览',
              tint: Colors.deepPurple,
              onTap: () => showStatsSheet(context),
            ),
            _tile(
              context,
              icon: Icons.build_outlined,
              title: '一键修复历史数据',
              tint: Colors.orange,
              onTap: () => _repair(context, p),
            ),
            _tile(
              context,
              icon: Icons.table_chart_outlined,
              title: '导出为 Excel (CSV)',
              tint: Colors.green,
              onTap: () => _exportCsv(context, p),
            ),
            _tile(
              context,
              icon: Icons.save_alt,
              title: '导出为 JSON',
              tint: Colors.blue,
              onTap: () => _exportJson(context, p),
            ),
            _tile(
              context,
              icon: Icons.file_upload_outlined,
              title: '导入 JSON',
              tint: Colors.blue,
              onTap: () => _importJson(context, p),
            ),
            _tile(
              context,
              icon: Icons.history,
              title: '恢复上次自动备份',
              tint: Colors.deepPurple,
              onTap: () => _restoreBackup(context, p),
            ),
            const Divider(),
            _sectionTitle(context, '批量清理'),
            _tile(
              context,
              icon: Icons.directions_bus_outlined,
              title: '按车型删除',
              tint: Colors.red,
              onTap: () => _deleteByModel(context, p),
            ),
            _tile(
              context,
              icon: Icons.location_city_outlined,
              title: '按地区删除',
              tint: Colors.red,
              onTap: () => _deleteByRegion(context, p),
            ),
            if (p.isFiltering)
              _tile(
                context,
                icon: Icons.filter_alt_outlined,
                title: '删除当前筛选（${p.filteredVehicles.length} 台）',
                tint: Colors.orange,
                onTap: () => _deleteFiltered(context, p),
              ),
            const Divider(),
            _sectionTitle(context, '危险区域', color: kRetakeColor),
            _tile(
              context,
              icon: Icons.dangerous_outlined,
              title: '清空全库',
              tint: kRetakeColor,
              titleColor: kRetakeColor,
              bold: true,
              onTap: () => _clearAll(context, p),
            ),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                '车迷牌簿 Flutter 多端版 · V9.5',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    Color? tint,
    Color? titleColor,
    bool bold = false,
  }) {
    final color = tint ?? Theme.of(context).colorScheme.primary;
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: titleColor,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(subtitle, style: const TextStyle(fontSize: 11)),
      onTap: onTap,
    );
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    try {
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.platformDefault);
      if (!ok && context.mounted) {
        showAppSnack(context, '无法打开链接：$url', error: true);
      }
    } catch (e) {
      if (context.mounted) {
        showAppSnack(context, '无法打开链接：$e', error: true);
      }
    }
  }

  Future<void> _repair(BuildContext context, VehicleProvider p) async {
    final ok = await AppDialogs.confirm(
      context,
      title: '一键修复历史数据',
      message: '将自动清洗公司名称、剥离车型括号等历史数据，是否继续？',
    );
    if (!ok || !context.mounted) return;
    final n = await p.repairData();
    if (!context.mounted) return;
    showAppSnack(context, '修复完成！共优化了 $n 台车辆的信息', success: true);
  }

  Future<void> _exportCsv(BuildContext context, VehicleProvider p) async {
    final messenger = ScaffoldMessenger.of(context);
    var data = p.vehicles;
    if (p.isFiltering) {
      final scope = await AppDialogs.exportScope(
        context,
        filteredCount: p.filteredVehicles.length,
      );
      if (scope == null) return;
      if (scope == ExportScope.filtered) data = p.filteredVehicles;
    }
    if (!context.mounted) return;
    final name = await AppDialogs.input(
      context,
      title: '导出 Excel (CSV)',
      message: '将导出为 UTF-8 CSV 文件（Excel/WPS 可直接打开），请输入文件名：',
      initial: '车迷牌簿数据',
      okText: '导出',
    );
    if (name == null) return;
    final fileName = name.trim().isEmpty ? '车迷牌簿数据' : name.trim();
    try {
      await saveTextFile(
        fileName: '$fileName.csv',
        content: buildCsv(data),
        mimeType: 'text/csv',
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text('导出失败：$e'),
        backgroundColor: kRetakeColor,
      ));
      return;
    }
    messenger.showSnackBar(SnackBar(
      content: Text('CSV 导出成功！共 ${data.length} 台'),
    ));
  }

  Future<void> _exportJson(BuildContext context, VehicleProvider p) async {
    final messenger = ScaffoldMessenger.of(context);
    var data = p.vehicles;
    if (p.isFiltering) {
      final scope = await AppDialogs.exportScope(
        context,
        filteredCount: p.filteredVehicles.length,
      );
      if (scope == null) return;
      if (scope == ExportScope.filtered) data = p.filteredVehicles;
    }
    if (!context.mounted) return;
    final name = await AppDialogs.input(
      context,
      title: '导出 JSON',
      message: '将导出为 JSON 文件，请输入文件名：',
      initial: 'bus_data_backup',
      okText: '导出',
    );
    if (name == null) return;
    final fileName = name.trim().isEmpty ? 'bus_data_backup' : name.trim();
    final content = const JsonEncoder.withIndent('  ')
        .convert(data.map((v) => v.toJson()).toList());
    try {
      await saveTextFile(
        fileName: '$fileName.json',
        content: content,
        mimeType: 'application/json',
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text('导出失败：$e'),
        backgroundColor: kRetakeColor,
      ));
      return;
    }
    messenger.showSnackBar(SnackBar(
      content: Text('JSON 导出成功！共 ${data.length} 台'),
    ));
  }

  Future<void> _importJson(BuildContext context, VehicleProvider p) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final content = await pickJsonFile();
      if (content == null || !context.mounted) return;
      final incoming = p.parseJsonBackup(content);
      final stats = p.previewJsonMerge(incoming);
      if (stats.updated > 0) {
        final ok = await AppDialogs.confirm(
          context,
          title: '确认恢复',
          message: '将合并 ${incoming.length} 台：新增 ${stats.added}，'
              '更新 ${stats.updated}（其中 ${stats.statusKept} 台保留本地已拍进度）。'
              '是否继续？',
          okText: '恢复',
        );
        if (!ok) return;
      }
      final result = await p.commitJsonImport(incoming);
      messenger.showSnackBar(SnackBar(
        content: Text('数据恢复成功！新增 ${result.added}，更新 ${result.updated}'),
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text('文件格式错误：$e'),
        backgroundColor: kRetakeColor,
      ));
    }
  }

  Future<void> _restoreBackup(BuildContext context, VehicleProvider p) async {
    final messenger = ScaffoldMessenger.of(context);
    final info = await p.latestBackupInfo();
    if (!context.mounted) return;
    if (info == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('暂无可用的自动备份')),
      );
      return;
    }
    final ok = await AppDialogs.confirm(
      context,
      title: '恢复自动备份',
      message: '最近的自动备份：${_fmt(info.time)}，共 ${info.count} 台车。'
          '恢复将合并到当前数据（保留较新的拍摄状态）。是否继续？',
      okText: '恢复',
    );
    if (!ok) return;
    final stats = await p.restoreLatestBackup();
    if (stats == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('暂无可用的自动备份')),
      );
      return;
    }
    messenger.showSnackBar(SnackBar(
      content: Text('已从备份恢复：新增 ${stats.added}，合并 ${stats.updated}'),
    ));
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  String _fmt(DateTime t) =>
      '${t.year}-${_two(t.month)}-${_two(t.day)} ${_two(t.hour)}:${_two(t.minute)}';

  Future<void> _deleteByModel(BuildContext context, VehicleProvider p) async {
    final models = p.uniqueModels;
    if (models.isEmpty) {
      showAppSnack(context, '暂无车型');
      return;
    }
    final selected = await AppDialogs.pickFromList(
      context,
      title: '选择要删除的车型',
      items: models,
    );
    if (selected == null || !context.mounted) return;
    final count = p.vehicles.where((v) => v.model == selected).length;
    final ok = await AppDialogs.confirm(
      context,
      title: '确认批量删除',
      message: '确定要删除车型【$selected】的全部 $count 台车吗？此操作不可逆！',
      okText: '删除',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final n = await p.deleteByModel(selected);
    if (!context.mounted) return;
    showAppSnack(context, '已删除 $n 台车型【$selected】的车辆', success: true);
  }

  Future<void> _deleteByRegion(BuildContext context, VehicleProvider p) async {
    final regions = p.uniqueRegionsWithoutAll;
    if (regions.isEmpty) {
      showAppSnack(context, '暂无地区');
      return;
    }
    final selected = await AppDialogs.pickFromList(
      context,
      title: '选择要删除的地区',
      items: regions,
    );
    if (selected == null || !context.mounted) return;
    final count = p.vehicles.where((v) => v.region == selected).length;
    final ok = await AppDialogs.confirm(
      context,
      title: '确认批量删除',
      message: '确定要删除地区【$selected】的全部 $count 台车吗？此操作不可逆！',
      okText: '删除',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final n = await p.deleteByRegion(selected);
    if (!context.mounted) return;
    showAppSnack(context, '已删除 $n 台地区【$selected】的车辆', success: true);
  }

  Future<void> _deleteFiltered(BuildContext context, VehicleProvider p) async {
    final count = p.filteredVehicles.length;
    final ok = await AppDialogs.confirm(
      context,
      title: '确认批量删除',
      message: '确定要删除当前筛选出的 $count 台车吗？此操作不可逆！',
      okText: '删除',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final n = await p.deleteFiltered();
    if (!context.mounted) return;
    showAppSnack(context, '已删除 $n 台', success: true);
  }

  Future<void> _clearAll(BuildContext context, VehicleProvider p) async {
    final ok = await AppDialogs.confirm(
      context,
      title: '清空全库',
      message: '⚠️ 高危！确定要清空所有车辆吗？此操作不可逆（自动备份仍会保留一份）。',
      okText: '清空',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await p.clearAll();
    if (!context.mounted) return;
    showAppSnack(context, '数据库已清空');
  }
}
