import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/vehicle_provider.dart';
import 'theme.dart';

Future<void> showStatsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const StatsSheet(),
  );
}

class StatsSheet extends StatelessWidget {
  const StatsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<VehicleProvider>();
    final scheme = Theme.of(context).colorScheme;
    final total = p.totalCount;
    final done = p.shotCount;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.88,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
            child: Row(
              children: [
                Icon(Icons.bar_chart_rounded, color: scheme.primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '统计概览',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          if (total == 0)
            const Expanded(
              child: Center(
                child: Text('暂无数据', style: TextStyle(color: Colors.grey)),
              ),
            )
          else
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _StatBlock(
                    title: '总体进度',
                    rows: [StatRow('已拍 / 总数', total, done)],
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, c) {
                      final twoCols = c.maxWidth >= 720;
                      final w =
                          twoCols ? (c.maxWidth - 12) / 2 : c.maxWidth;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final (title, field) in const [
                            ('按地区', 'region'),
                            ('按状态', 'status'),
                            ('按公司', 'company'),
                            ('按车型', 'model'),
                          ])
                            SizedBox(
                              width: w,
                              child: _StatBlock(
                                title: title,
                                rows: p.aggregateBy(field),
                                colorByStatus: field == 'status',
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatBlock extends StatelessWidget {
  final String title;
  final List<StatRow> rows;
  final bool colorByStatus;

  const _StatBlock({
    required this.title,
    required this.rows,
    this.colorByStatus = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          for (final r in rows.take(8)) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    r.key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${r.done}/${r.total}（${(r.pct * 100).round()}%）',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: r.pct,
                minHeight: 5,
                backgroundColor: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation(
                  colorByStatus && _isStatus(r.key)
                      ? statusColorOf(r.key, scheme)
                      : scheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 9),
          ],
          if (rows.length > 8)
            Text(
              '…其余 ${rows.length - 8} 项',
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
          if (rows.isEmpty)
            Text(
              '暂无数据',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }

  bool _isStatus(String key) =>
      key == '未拍' || key == '已拍原色' || key == '已拍广告' || key == '待重拍';
}
