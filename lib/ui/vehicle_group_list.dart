import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/import_parser.dart' show adKeywords;
import '../model/vehicle.dart';
import '../state/vehicle_provider.dart';

class VehicleGroupList extends StatelessWidget {
  final VehicleProvider provider;
  const VehicleGroupList({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final groups = provider.groupedData;

    if (groups.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
            children: [
              Icon(Icons.inbox_outlined, size: 64, color: Theme.of(context).disabledColor),
              const SizedBox(height: 16),
              Text('暂无匹配数据，请先导入',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).disabledColor,
                      )),
            ],
          ),
        ),
      );
    }

    return SliverList.builder(
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        return _GroupCard(group: group);
      },
    );
  }
}

class _GroupCard extends StatelessWidget {
  final GroupData group;
  const _GroupCard({required this.group});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<VehicleProvider>();
    final collapsed = p.isCollapsed(group.name);
    final cs = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => p.toggleGroup(group.name),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: collapsed ? -0.25 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.expand_more, color: cs.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      group.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${group.items.length} 台',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: cs.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '进度 ${group.shotCount}/${group.items.length}',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 200),
            crossFadeState: collapsed ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth > 900
                      ? 3
                      : constraints.maxWidth > 600
                          ? 2
                          : 1;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      childAspectRatio: 2.6,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: group.items.length,
                    itemBuilder: (context, i) => VehicleCard(vehicle: group.items[i]),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VehicleCard extends StatelessWidget {
  final Vehicle vehicle;
  const VehicleCard({super.key, required this.vehicle});

  Color _statusColor(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return switch (vehicle.statusColor) {
      StatusColor.green => Colors.green,
      StatusColor.amber => Colors.orange,
      StatusColor.red => Colors.red,
      StatusColor.gray => cs.outline,
    };
  }

  Future<void> _onTap(BuildContext context) async {
    final p = context.read<VehicleProvider>();
    final result = await p.cycleStatus(vehicle.id);
    if (result != null && result.startsWith('NEED_AD:')) {
      final nextStatus = result.substring('NEED_AD:'.length);
      if (!context.mounted) return;
      final controller = TextEditingController(text: vehicle.adInfo);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('请输入广告内容'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: '例如：东鹏特饮 车身广告'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确定')),
          ],
        ),
      );
      if (confirmed == true) {
        await p.applyStatus(vehicle.id, nextStatus, controller.text.trim());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(context);
    final showAd = vehicle.status == '已拍广告' && vehicle.adInfo.isNotEmpty;
    final hasRemark = vehicle.remark.isNotEmpty ||
        adKeywords.any((k) => vehicle.adInfo.contains(k));

    return InkWell(
      onTap: () => _onTap(context),
      onLongPress: () => _showDetail(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: vehicle.isShot
                ? statusColor.withValues(alpha: 0.5)
                : Theme.of(context).dividerColor,
            width: vehicle.isShot ? 1.5 : 1,
          ),
          color: vehicle.isShot ? statusColor.withValues(alpha: 0.04) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.plate,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '自编: ${vehicle.idCode}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).disabledColor,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    vehicle.status,
                    style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                vehicle.route,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${vehicle.region} | ${vehicle.company}',
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  vehicle.model,
                  style: Theme.of(context).textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            if (hasRemark || showAd)
              Row(
                children: [
                  if (hasRemark)
                    Expanded(
                      child: Text(
                        '📝 ${vehicle.remark.isEmpty ? vehicle.adInfo : vehicle.remark}',
                        style: Theme.of(context).textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  if (showAd)
                    Flexible(
                      child: Text(
                        '📢 ${vehicle.adInfo}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.orange.shade800,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(vehicle.plate,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        )),
              ),
              const Divider(height: 24),
              _detailRow('自编号', vehicle.idCode),
              _detailRow('线路', vehicle.route),
              _detailRow('车型', vehicle.model),
              _detailRow('公司', vehicle.company),
              _detailRow('地区', vehicle.region),
              _detailRow('状态', vehicle.status),
              if (vehicle.adInfo.isNotEmpty) _detailRow('广告', vehicle.adInfo),
              if (vehicle.remark.isNotEmpty) _detailRow('备注', vehicle.remark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 60,
            child: Text(label,
                style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
