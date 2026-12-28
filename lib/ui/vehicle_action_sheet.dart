import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../model/vehicle.dart';
import '../state/vehicle_provider.dart';
import 'app_dialogs.dart';
import 'theme.dart';

/// 打开车辆操作弹层
Future<void> showVehicleActionSheet(BuildContext context, String vehicleId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => VehicleActionSheet(vehicleId: vehicleId),
  );
}

class VehicleActionSheet extends StatefulWidget {
  final String vehicleId;
  const VehicleActionSheet({super.key, required this.vehicleId});

  @override
  State<VehicleActionSheet> createState() => _VehicleActionSheetState();
}

class _VehicleActionSheetState extends State<VehicleActionSheet> {
  late String _currentId;
  final _adCtrl = TextEditingController();
  final _remarkCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _currentId = widget.vehicleId;
    final v = _findVehicle(context.read<VehicleProvider>());
    if (v != null) {
      _adCtrl.text = v.adInfo;
      _remarkCtrl.text = v.remark;
    }
  }

  @override
  void dispose() {
    _adCtrl.dispose();
    _remarkCtrl.dispose();
    super.dispose();
  }

  Vehicle? _findVehicle(VehicleProvider p, [String? id]) {
    final target = id ?? _currentId;
    for (final v in p.vehicles) {
      if (v.id == target) return v;
    }
    return null;
  }

  void _syncAll(Vehicle v) {
    _adCtrl.text = v.adInfo;
    _remarkCtrl.text = v.remark;
  }

  void _syncAd(Vehicle v) {
    if (_adCtrl.text != v.adInfo) _adCtrl.text = v.adInfo;
  }

  Future<void> _setStatus(Vehicle v, String status) async {
    final p = context.read<VehicleProvider>();
    var adInfo = v.adInfo;
    if (status == '已拍广告') {
      final input = await AppDialogs.input(
        context,
        title: '填写广告内容',
        message: '为 ${v.plate} 填写广告内容（可留空）：',
        initial: v.adInfo,
        okText: '保存',
      );
      if (input != null) adInfo = input;
    }
    await p.updateVehicle(v.copyWith(status: status, adInfo: adInfo));
    if (!mounted) return;
    final latest = _findVehicle(p);
    if (latest != null) _syncAd(latest);
    if (!p.filteredVehicles.any((e) => e.id == v.id)) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('${v.plate} 已不在当前筛选范围内')));
      return;
    }
    showAppSnack(context, '已将 ${v.plate} 标记为 $status', success: true);
  }

  Future<void> _saveDetail(Vehicle v) async {
    final p = context.read<VehicleProvider>();
    await p.updateVehicle(v.copyWith(
      adInfo: _adCtrl.text.trim(),
      remark: _remarkCtrl.text.trim(),
    ));
    if (!mounted) return;
    showAppSnack(context, '已保存 ${v.plate} 的备注/广告', success: true);
  }

  Future<void> _nextUnshot() async {
    final p = context.read<VehicleProvider>();
    final list = p.filteredVehicles;
    if (list.isEmpty) {
      showAppSnack(context, '当前筛选范围内没有车辆');
      return;
    }
    final cur = list.indexWhere((e) => e.id == _currentId);
    for (var step = 1; step <= list.length; step++) {
      final cand = list[(cur + step) % list.length];
      if (cand.status == '未拍') {
        setState(() => _currentId = cand.id);
        _syncAll(cand);
        final remaining = list.where((e) => e.status == '未拍').length;
        showAppSnack(
          context,
          '已跳到下一台未拍：${cand.plate}（剩余 $remaining 台）',
          success: true,
        );
        return;
      }
    }
    showAppSnack(context, '当前筛选范围内已全部拍完 🎉', success: true);
  }

  Future<void> _delete(Vehicle v) async {
    final ok = await AppDialogs.confirm(
      context,
      title: '删除车辆',
      message: '确定要从数据库中永久删除 ${v.plate} 吗？',
      okText: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    final p = context.read<VehicleProvider>();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    await p.deleteByUniqueKey(v.uniqueKey);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('已删除车辆 ${v.plate}')));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<VehicleProvider>();
    final v = _findVehicle(p);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (v == null) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('车辆不存在')),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.plate,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '自编: ${v.idCode}',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${v.route} · ${v.model} · ${v.region} | ${v.company}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _nextUnshot,
                    icon: const Icon(Icons.skip_next, size: 18),
                    label: const Text('下一台未拍'),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in statusList)
                    _StatusButton(
                      status: s,
                      selected: v.status == s,
                      onTap: () => _setStatus(v, s),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              const Text('广告内容',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              TextField(
                controller: _adCtrl,
                decoration:
                    const InputDecoration(hintText: '仅「已拍广告」时填写'),
              ),
              const SizedBox(height: 14),
              const Text('备注',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              TextField(
                controller: _remarkCtrl,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(hintText: '备注信息...'),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _saveDetail(v),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('保存备注/广告'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _delete(v),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kRetakeColor,
                  side: BorderSide(color: kRetakeColor.withValues(alpha: 0.5)),
                ),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('删除此车辆'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusButton extends StatelessWidget {
  final String status;
  final bool selected;
  final VoidCallback onTap;

  const _StatusButton({
    required this.status,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = statusColorOf(status, scheme);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.35),
          ),
        ),
        child: Text(
          status,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : color,
          ),
        ),
      ),
    );
  }
}
