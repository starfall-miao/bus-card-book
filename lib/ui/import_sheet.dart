import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/vehicle_provider.dart';

class ImportSheet extends StatefulWidget {
  const ImportSheet({super.key});

  @override
  State<ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<ImportSheet> {
  @override
  Widget build(BuildContext context) {
    final p = context.watch<VehicleProvider>();
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('导入车辆数据',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('粘贴维基百科或表格数据，系统会自动解析并智能合并',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(labelText: '地区', hintText: '如：广州'),
                  onChanged: p.setImportRegion,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(labelText: '公司', hintText: '支持简写如一汽/番广'),
                  onChanged: p.setImportCompany,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(labelText: '车型', hintText: '可带分公司后缀'),
                  onChanged: p.setImportModel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            maxLines: 6,
            minLines: 4,
            decoration: const InputDecoration(
              hintText: '在此粘贴维基或表格数据...\n每行一台车，支持制表符分隔或自由文本',
            ),
            onChanged: p.setRawText,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () => _parseAndMerge(context),
                  icon: const Icon(Icons.auto_fix_high),
                  label: const Text('解析并智能合并'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: p.clearImportInputs,
                  icon: const Icon(Icons.clear_all),
                  label: const Text('清空'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '提示：点击车辆卡片可切换拍摄状态（未拍→已拍原色→已拍广告→待重拍），长按查看详情',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _parseAndMerge(BuildContext context) async {
    final p = context.read<VehicleProvider>();
    final stats = p.parseAndMerge();
    if (!mounted) return;
    if (stats.added + stats.updated + stats.reset == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('未能解析出数据，请检查格式'), backgroundColor: Colors.orange),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('导入完成！\n新增：${stats.added} 台 · 更新：${stats.updated} 台 · 重置状态：${stats.reset} 台'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
      Navigator.of(context).pop();
    }
  }
}
