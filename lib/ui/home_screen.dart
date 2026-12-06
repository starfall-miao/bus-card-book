import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/vehicle_provider.dart';
import 'data_drawer.dart';
import 'import_sheet.dart';
import 'search_bar.dart';
import 'vehicle_group_list.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<VehicleProvider>().load();
    });
  }

  void _openImportSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const ImportSheet(),
    );
  }

  void _openDrawer() => _scaffoldKey.currentState?.openEndDrawer();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VehicleProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    if (!provider.loaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      endDrawer: const DataDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'import',
        onPressed: _openImportSheet,
        icon: const Icon(Icons.paste),
        label: const Text('导入数据'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => provider.load(),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 120,
              pinned: true,
              backgroundColor: colorScheme.surface,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: const Icon(Icons.menu),
                onPressed: _openDrawer,
              ),
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🚌', style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '车迷牌簿',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '总数 ${provider.totalCount}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // 总体进度
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: _OverallProgress(
                  total: provider.totalCount,
                  shot: provider.shotCount,
                ),
              ),
            ),
            // 搜索与筛选
            SliverToBoxAdapter(
              child: SearchAndFilterBar(provider: provider),
            ),
            // 分组车辆列表
            VehicleGroupList(provider: provider),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

class _OverallProgress extends StatelessWidget {
  final int total;
  final int shot;
  const _OverallProgress({required this.total, required this.shot});

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : shot / total;
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('总体拍摄进度',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        )),
                Text('$shot / $total',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    )),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: colorScheme.surfaceContainerHighest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
