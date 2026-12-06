import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/data_io.dart';
import '../state/vehicle_provider.dart';

class DataDrawer extends StatelessWidget {
  const DataDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<VehicleProvider>();
    final cs = Theme.of(context).colorScheme;

    return Drawer(
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: cs.primaryContainer),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('🚌 车迷牌簿',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          )),
                  const SizedBox(height: 8),
                  Text('${p.totalCount} 台车 · 已拍 ${p.shotCount} 台',
                      style: TextStyle(color: cs.onPrimaryContainer)),
                ],
              ),
            ),

            // 💾 数据管理
            _sectionTitle(context, '💾 数据管理'),
            ListTile(
              leading: const Icon(Icons.download, color: Colors.blue),
              title: const Text('导出当前数据库'),
              subtitle: const Text('保存为 JSON 备份'),
              onTap: () async {
                final json = p.exportJson();
                try {
                  await exportData('bus_data_backup.json', json);
                  if (context.mounted) {
                    Navigator.pop(context);
                    _toast(context, '导出成功');
                  }
                } catch (e) {
                  if (context.mounted) _toast(context, '导出失败: $e', error: true);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.upload, color: Colors.green),
              title: const Text('导入备份数据'),
              subtitle: const Text('从 JSON 文件恢复'),
              onTap: () async {
                try {
                  final content = await importBackupFile();
                  if (content == null) return;
                  await p.importBackup(content);
                  if (context.mounted) {
                    Navigator.pop(context);
                    _toast(context, '数据恢复成功');
                  }
                } catch (e) {
                  if (context.mounted) _toast(context, '文件格式错误: $e', error: true);
                }
              },
            ),

            const Divider(),

            // 🗑️ 批量清理
            _sectionTitle(context, '🗑️ 批量清理'),
            ListTile(
              leading: const Icon(Icons.directions_bus_outlined, color: Colors.red),
              title: const Text('按车型删除'),
              onTap: () => _deleteByModel(context, p),
            ),
            ListTile(
              leading: const Icon(Icons.location_city, color: Colors.red),
              title: const Text('按地区删除'),
              onTap: () => _deleteByRegion(context, p),
            ),
            if (p.hasActiveFilter)
              ListTile(
                leading: const Icon(Icons.filter_alt, color: Colors.orange),
                title: Text('删除当前筛选 (${p.filteredVehicles.length}台)'),
                onTap: () async {
                  final confirmed = await _confirm(
                    context,
                    '⚠️ 警告',
                    '确定要删除当前筛选出的 ${p.filteredVehicles.length} 台车吗？',
                  );
                  if (confirmed == true) {
                    final n = await p.deleteFiltered();
                    if (context.mounted) {
                      Navigator.pop(context);
                      _toast(context, '已删除 $n 台');
                    }
                  }
                },
              ),

            const Divider(),

            // ☢️ 危险区域
            _sectionTitle(context, '☢️ 危险区域', color: Colors.red),
            ListTile(
              leading: const Icon(Icons.dangerous, color: Colors.red),
              title: const Text('清空全库数据',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              onTap: () async {
                final confirmed = await _confirm(
                  context,
                  '⚠️ 高危操作',
                  '确定要清空数据库里的所有车辆吗？此操作不可逆！',
                  danger: true,
                );
                if (confirmed == true) {
                  await p.clearAll();
                  if (context.mounted) {
                    Navigator.pop(context);
                    _toast(context, '数据库已清空');
                  }
                }
              },
            ),

            const Divider(),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '车迷牌簿 Flutter 多端版\n数据本地存储，与 Web 版互通',
                style: TextStyle(color: Colors.grey, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color ?? Theme.of(context).disabledColor,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Future<void> _deleteByModel(BuildContext context, VehicleProvider p) async {
    final models = p.uniqueModels;
    if (models.isEmpty) return _toast(context, '暂无车型');
    if (!context.mounted) return;
    final selected = await _pickFromList(context, '选择要删除的车型', models);
    if (selected == null) return;
    if (!context.mounted) return;
    final confirmed = await _confirm(context, '确认删除', '删除车型【$selected】的全部车辆？');
    if (confirmed == true) {
      final n = await p.deleteByModel(selected);
      if (context.mounted) {
        Navigator.pop(context);
        _toast(context, '已删除 $n 台');
      }
    }
  }

  Future<void> _deleteByRegion(BuildContext context, VehicleProvider p) async {
    final regions = p.uniqueRegions.where((r) => r != '全部').toList();
    if (regions.isEmpty) return _toast(context, '暂无地区');
    if (!context.mounted) return;
    final selected = await _pickFromList(context, '选择要删除的地区', regions);
    if (selected == null) return;
    if (!context.mounted) return;
    final confirmed = await _confirm(context, '确认删除', '删除地区【$selected】的全部车辆？');
    if (confirmed == true) {
      final n = await p.deleteByRegion(selected);
      if (context.mounted) {
        Navigator.pop(context);
        _toast(context, '已删除 $n 台');
      }
    }
  }

  Future<String?> _pickFromList(BuildContext context, String title, List<String> items) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: items
            .map((e) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, e),
                  child: Text(e),
                ))
            .toList(),
      ),
    );
  }

  Future<bool?> _confirm(BuildContext context, String title, String content,
      {bool danger = false}) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: Colors.red) : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _toast(BuildContext context, String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red : null,
      ),
    );
  }
}
