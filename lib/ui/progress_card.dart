import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../model/vehicle.dart';
import '../state/vehicle_provider.dart';
import 'theme.dart';

class ProgressCard extends StatelessWidget {
  const ProgressCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<VehicleProvider>();
    final list = p.filteredVehicles;
    final total = list.length;
    final shot = p.shotCountOf(list);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pct = total == 0 ? 0 : (shot / total * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.isFiltering ? '当前筛选进度' : '总体拍摄进度',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (total > 0) ...[
                  Text(
                    '$pct%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(
                  '$shot / $total',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : shot / total,
                minHeight: 9,
                backgroundColor:
                    isDark ? const Color(0xFF1F2937) : const Color(0xFFE2E8F0),
                valueColor: const AlwaysStoppedAnimation(kPrimary),
              ),
            ),
            if (total > 0) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in statusList)
                    _BreakdownChip(
                      status: s,
                      count: p.statusCount(list, s),
                      selected: p.statusFilters.contains(s),
                      onTap: () => p.toggleStatusFilter(s),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BreakdownChip extends StatelessWidget {
  final String status;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _BreakdownChip({
    required this.status,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dot = statusColorOf(status, scheme);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary
              : (isDark ? const Color(0xFF1F2937) : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? scheme.primary
                : (isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? Colors.white : dot,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$status $count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
