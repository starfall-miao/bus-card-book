import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/vehicle_provider.dart';
import '../ui/control_panel.dart';
import '../ui/data_drawer.dart';
import '../ui/import_sheet.dart';
import '../ui/page_width.dart';
import '../ui/progress_card.dart';
import '../ui/theme.dart';
import '../ui/unassigned_bar.dart';
import '../ui/vehicle_tree.dart';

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
      if (!mounted) return;
      final p = context.read<VehicleProvider>();
      if (!p.loaded) p.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<VehicleProvider>();
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!p.loaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      endDrawer: const DataDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'import-fab',
        onPressed: () => showImportSheet(context),
        elevation: 3,
        backgroundColor:
            isDark ? const Color(0xFF312E81) : const Color(0xFFE0E7FF),
        foregroundColor: isDark ? const Color(0xFFC7D2FE) : kPrimary,
        icon: const Icon(Icons.note_add_outlined),
        label: const Text(
          '导入数据',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => p.load(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              toolbarHeight: 64,
              leading: IconButton(
                tooltip: '菜单',
                icon: const Icon(Icons.menu),
                onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
              ),
              title: Row(
                children: [
                  Icon(Icons.directions_bus_filled, color: scheme.primary),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text(
                      '车迷牌簿',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'V9.5',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E3A8A)
                          : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '总数 ${p.totalCount}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? const Color(0xFF93C5FD)
                            : const Color(0xFF3B82F6),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
              ],
            ),
            SliverToBoxAdapter(
              child: PageWidth(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: const ProgressCard(),
              ),
            ),
            const SliverToBoxAdapter(
              child: PageWidth(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: ControlPanel(),
              ),
            ),
            const SliverToBoxAdapter(
              child: PageWidth(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: UnassignedBar(),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 4)),
            const VehicleTree(),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}
