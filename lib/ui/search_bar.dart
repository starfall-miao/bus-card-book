import 'package:flutter/material.dart';

import '../state/vehicle_provider.dart';

class SearchAndFilterBar extends StatefulWidget {
  final VehicleProvider provider;
  const SearchAndFilterBar({super.key, required this.provider});

  @override
  State<SearchAndFilterBar> createState() => _SearchAndFilterBarState();
}

class _SearchAndFilterBarState extends State<SearchAndFilterBar> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: '🔍 车牌 / 备注',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: p.setSearchPlate,
                  ),
                ),
                IconButton(
                  tooltip: _expanded ? '收起筛选' : '展开筛选',
                  icon: Icon(_expanded ? Icons.filter_alt_off : Icons.filter_alt),
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
              ],
            ),
            if (_expanded) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(hintText: '🔍 线路'),
                      onChanged: p.setSearchRoute,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(hintText: '🔍 自编'),
                      onChanged: p.setSearchId,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  // 地区筛选
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: p.filterRegion,
                      decoration: const InputDecoration(
                        labelText: '📍 地区',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      items: p.uniqueRegions
                          .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                          .toList(),
                      onChanged: (v) => p.setFilterRegion(v ?? '全部'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  // 分组
                  Expanded(
                    child: SegmentedButton<GroupBy>(
                      segments: const [
                        ButtonSegment(value: GroupBy.route, label: Text('线路'), icon: Icon(Icons.route)),
                        ButtonSegment(value: GroupBy.model, label: Text('车型'), icon: Icon(Icons.directions_bus)),
                      ],
                      selected: {p.groupBy},
                      onSelectionChanged: (s) => p.setGroupBy(s.first),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SegmentedButton<GroupBy>(
                      segments: const [
                        ButtonSegment(value: GroupBy.company, label: Text('公司'), icon: Icon(Icons.business)),
                        ButtonSegment(value: GroupBy.region, label: Text('地区'), icon: Icon(Icons.public)),
                      ],
                      selected: {p.groupBy},
                      onSelectionChanged: (s) => p.setGroupBy(s.first),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<SortBy>(
                      segments: const [
                        ButtonSegment(value: SortBy.name, label: Text('按名称'), icon: Icon(Icons.sort_by_alpha)),
                        ButtonSegment(value: SortBy.count, label: Text('按数量'), icon: Icon(Icons.numbers)),
                      ],
                      selected: {p.sortBy},
                      onSelectionChanged: (s) => p.setSortBy(s.first),
                    ),
                  ),
                  if (p.hasActiveFilter)
                    Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          p.clearSearch();
                          p.setFilterRegion('全部');
                        },
                        icon: const Icon(Icons.clear),
                        label: Text('${p.filteredVehicles.length}'),
                      ),
                    ),
                ],
              ),
            ],
            if (p.hasActiveFilter && !_expanded)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    label: Text('筛选中：${p.filteredVehicles.length} 台'),
                    deleteIcon: const Icon(Icons.clear, size: 18),
                    onDeleted: () {
                      p.clearSearch();
                      p.setFilterRegion('全部');
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
