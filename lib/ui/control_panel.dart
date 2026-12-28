import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../model/vehicle.dart';
import '../state/vehicle_provider.dart';

class ControlPanel extends StatefulWidget {
  const ControlPanel({super.key});

  @override
  State<ControlPanel> createState() => _ControlPanelState();
}

class _ControlPanelState extends State<ControlPanel> {
  final _plateCtrl = TextEditingController();
  final _routeCtrl = TextEditingController();
  final _idCtrl = TextEditingController();

  @override
  void dispose() {
    _plateCtrl.dispose();
    _routeCtrl.dispose();
    _idCtrl.dispose();
    super.dispose();
  }

  void _reset(VehicleProvider p) {
    _plateCtrl.clear();
    _routeCtrl.clear();
    _idCtrl.clear();
    p.clearAllFilters();
  }

  void _clearField(TextEditingController c, void Function(String) setter) {
    c.clear();
    setter('');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<VehicleProvider>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _plateCtrl,
              onChanged: p.setSearchPlate,
              decoration: InputDecoration(
                hintText: '车牌 / 备注',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _plateCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () =>
                            _clearField(_plateCtrl, p.setSearchPlate),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _routeCtrl,
                    onChanged: p.setSearchRoute,
                    decoration: InputDecoration(
                      hintText: '线路',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _routeCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () =>
                                  _clearField(_routeCtrl, p.setSearchRoute),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _idCtrl,
                    onChanged: p.setSearchId,
                    decoration: InputDecoration(
                      hintText: '自编',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _idCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () =>
                                  _clearField(_idCtrl, p.setSearchId),
                            ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: '全部',
                  selected: p.statusFilters.isEmpty && !p.onlyUnassigned,
                  onTap: p.clearStatusFilters,
                ),
                for (final s in statusList)
                  _FilterChip(
                    label: s,
                    selected: p.statusFilters.contains(s),
                    onTap: () => p.toggleStatusFilter(s),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _SelectBox(
                  icon: Icons.location_on_outlined,
                  text: p.filterRegion == '全部' ? '全部地区' : p.filterRegion,
                  menuItems: [
                    for (final r in p.uniqueRegions)
                      PopupMenuItem<String>(
                        value: r,
                        child: Text(r == '全部' ? '全部地区' : r),
                      ),
                  ],
                  onSelected: p.setFilterRegion,
                ),
                _SelectBox(
                  icon: Icons.grid_view,
                  text: switch (p.groupBy) {
                    GroupBy.route => '按线路',
                    GroupBy.model => '按车型',
                    GroupBy.company => '按公司',
                    GroupBy.region => '按地区',
                  },
                  menuItems: const [
                    PopupMenuItem(value: 'route', child: Text('按线路')),
                    PopupMenuItem(value: 'model', child: Text('按车型')),
                    PopupMenuItem(value: 'company', child: Text('按公司')),
                    PopupMenuItem(value: 'region', child: Text('按地区')),
                  ],
                  onSelected: (v) {
                    final g = switch (v) {
                      'model' => GroupBy.model,
                      'company' => GroupBy.company,
                      'region' => GroupBy.region,
                      _ => GroupBy.route,
                    };
                    p.setGroupBy(g);
                  },
                ),
                _SelectBox(
                  icon: Icons.sort,
                  text: p.sortBy == SortBy.name ? '按名称排序' : '按数量排序',
                  menuItems: const [
                    PopupMenuItem(value: 'name', child: Text('按名称排序')),
                    PopupMenuItem(value: 'count', child: Text('按数量排序')),
                  ],
                  onSelected: (v) =>
                      p.setSortBy(v == 'count' ? SortBy.count : SortBy.name),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: p.expandAll,
                  icon: const Icon(Icons.unfold_more, size: 18),
                  label: const Text('展开全部'),
                ),
                TextButton.icon(
                  onPressed: p.collapseAll,
                  icon: const Icon(Icons.unfold_less, size: 18),
                  label: const Text('收起全部'),
                ),
                if (p.isFiltering)
                  TextButton.icon(
                    onPressed: () => _reset(p),
                    icon: const Icon(Icons.filter_alt_off, size: 18),
                    label: Text('重置筛选（${p.filteredVehicles.length} 台）'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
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
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _SelectBox extends StatelessWidget {
  final IconData icon;
  final String text;
  final List<PopupMenuItem<String>> menuItems;
  final ValueChanged<String> onSelected;

  const _SelectBox({
    required this.icon,
    required this.text,
    required this.menuItems,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<String>(
      onSelected: onSelected,
      itemBuilder: (_) => menuItems,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down, size: 18, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
