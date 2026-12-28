import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/vehicle_provider.dart';
import 'theme.dart';

class UnassignedBar extends StatelessWidget {
  const UnassignedBar({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<VehicleProvider>();
    if (p.unassignedCount == 0 && !p.onlyUnassigned) {
      return const SizedBox.shrink();
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: kAdColor.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kAdColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: kAdColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '有 ${p.unassignedCount} 台车未分配线路'
              '${p.onlyUnassigned ? '（当前筛选范围内 ${p.filteredUnassignedCount} 台）' : ''}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: p.toggleUnassigned,
            child: Text(p.onlyUnassigned ? '退出筛选' : '查看待分配'),
          ),
        ],
      ),
    );
  }
}
