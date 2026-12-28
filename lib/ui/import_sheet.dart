import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/company_data.dart';
import '../logic/import_parser.dart';
import '../state/vehicle_provider.dart';
import 'app_dialogs.dart';
import 'theme.dart';

/// 打开导入面板
Future<void> showImportSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const ImportSheet(),
  );
}

class ImportSheet extends StatefulWidget {
  const ImportSheet({super.key});

  @override
  State<ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<ImportSheet> {
  final _regionCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _rawCtrl = TextEditingController();
  final _companyFocus = FocusNode();
  Timer? _debounce;
  ImportPreview? _preview;

  @override
  void initState() {
    super.initState();
    _companyFocus.addListener(_onCompanyFocus);
    for (final c in [_regionCtrl, _companyCtrl, _modelCtrl, _rawCtrl]) {
      c.addListener(_schedulePreview);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _companyFocus.removeListener(_onCompanyFocus);
    _regionCtrl.dispose();
    _companyCtrl.dispose();
    _modelCtrl.dispose();
    _rawCtrl.dispose();
    _companyFocus.dispose();
    super.dispose();
  }

  void _onCompanyFocus() {
    if (mounted) setState(() {});
  }

  void _schedulePreview() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _preview = _computePreview());
    });
  }

  ImportPreview _computePreview() {
    final p = context.read<VehicleProvider>();
    return p.previewImport(
      rawText: _rawCtrl.text,
      importRegion: _regionCtrl.text,
      importCompany: _companyCtrl.text,
      importModel: _modelCtrl.text,
    );
  }

  List<String> _suggestions() {
    final q = _companyCtrl.text.trim().toLowerCase();
    final list = q.isEmpty
        ? companyList
        : companyList.where((c) => c.toLowerCase().contains(q)).toList();
    return list.take(8).toList();
  }

  void _pickCompany(String name) {
    _companyCtrl.text = name;
    _companyCtrl.selection = TextSelection.collapsed(offset: name.length);
    _companyFocus.unfocus();
    setState(() => _preview = _computePreview());
  }

  Future<void> _confirmMerge() async {
    if (_rawCtrl.text.trim().isEmpty) {
      showAppSnack(context, '请先粘贴数据！', error: true);
      return;
    }
    final p = context.read<VehicleProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final preview = _computePreview();
    if (!mounted) return;
    setState(() => _preview = preview);
    if (preview.parsedCount == 0) {
      showAppSnack(context, '未能解析出有效数据', error: true);
      return;
    }
    if (preview.updated > 0) {
      final ok = await AppDialogs.confirm(
        context,
        title: '确认合并',
        message: '解析到 ${preview.parsedCount} 台：新增 ${preview.added} 台，'
            '将更新 ${preview.updated} 台（其中 ${preview.statusKept} 台已保留原拍摄进度）。'
            '是否合并？',
        okText: '合并',
      );
      if (!ok || !mounted) return;
    }
    final stats = p.commitImport(preview.prepared);
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('导入成功！新增 ${stats.added} 台，更新 ${stats.updated} 台'),
        backgroundColor: kStockColor,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final height =
        (MediaQuery.sizeOf(context).height - insets) * 0.92;
    final suggestions = _companyFocus.hasFocus ? _suggestions() : <String>[];

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '导入数据',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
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
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  TextField(
                    controller: _regionCtrl,
                    decoration: const InputDecoration(
                      hintText: '地区 (如:广州)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _companyCtrl,
                    focusNode: _companyFocus,
                    decoration: const InputDecoration(
                      hintText: '公司 (输入名称搜索)',
                    ),
                  ),
                  if (suggestions.isNotEmpty)
                    _CompanySuggestions(
                      items: suggestions,
                      onPick: _pickCompany,
                    ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _modelCtrl,
                    decoration: const InputDecoration(
                      hintText: '车型 (如:广汽 一分)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _rawCtrl,
                    minLines: 5,
                    maxLines: 10,
                    decoration: const InputDecoration(
                      hintText: '在此粘贴维基或表格数据...\n每行一台车，支持制表符或自由文本',
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_preview != null) _PreviewBox(preview: _preview!),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('取消'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: _confirmMerge,
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('解析并合并'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompanySuggestions extends StatelessWidget {
  final List<String> items;
  final ValueChanged<String> onPick;

  const _CompanySuggestions({required this.items, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        children: [
          for (final s in items)
            InkWell(
              onTap: () => onPick(s),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(
                  children: [
                    Icon(Icons.storefront_outlined,
                        size: 15, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PreviewBox extends StatelessWidget {
  final ImportPreview preview;
  const _PreviewBox({required this.preview});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rows = preview.rows;
    final skipped = preview.prepared.skipped;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              Text(
                '共 ${preview.parsedCount} 行',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              Text('新增 ${preview.added}',
                  style: const TextStyle(
                      fontSize: 12,
                      color: kStockColor,
                      fontWeight: FontWeight.w600)),
              Text('更新 ${preview.updated}',
                  style: const TextStyle(
                      fontSize: 12,
                      color: kAdColor,
                      fontWeight: FontWeight.w600)),
              if (preview.skippedCount > 0)
                Text('未识别 ${preview.skippedCount}',
                    style: const TextStyle(
                        fontSize: 12,
                        color: kRetakeColor,
                        fontWeight: FontWeight.w600)),
              if (preview.unassigned > 0)
                Text('线路待分配 ${preview.unassigned}',
                    style: const TextStyle(
                        fontSize: 12,
                        color: kAdColor,
                        fontWeight: FontWeight.w600)),
            ],
          ),
          if (rows.isNotEmpty) ...[
            const SizedBox(height: 10),
            const _PreviewRow(
              header: true,
              plate: '车牌',
              idCode: '自编',
              route: '线路',
              flag: '状态',
            ),
            for (final r in rows.take(80))
              _PreviewRow(
                plate: r.vehicle.plate,
                idCode: r.vehicle.idCode,
                route: r.vehicle.route,
                flag: r.isNew ? '新增' : '更新',
                isNew: r.isNew,
                warn: r.vehicle.route == '待分配',
              ),
            if (rows.length > 80)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '…其余 ${rows.length - 80} 行省略',
                  style: TextStyle(
                      fontSize: 11, color: scheme.onSurfaceVariant),
                ),
              ),
          ],
          if (skipped.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '未识别行（缺车牌）：${skipped.take(5).map((s) => s.text).join('；')}'
              '${skipped.length > 5 ? '…' : ''}',
              style: const TextStyle(fontSize: 11, color: kRetakeColor),
            ),
          ],
        ],
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  final bool header;
  final String plate;
  final String idCode;
  final String route;
  final String flag;
  final bool isNew;
  final bool warn;

  const _PreviewRow({
    this.header = false,
    required this.plate,
    required this.idCode,
    required this.route,
    required this.flag,
    this.isNew = false,
    this.warn = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final baseStyle = TextStyle(
      fontSize: header ? 11 : 12,
      fontWeight: header ? FontWeight.w700 : FontWeight.w500,
      color: header ? scheme.onSurfaceVariant : null,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            flex: 24,
            child: Text(plate,
                style: baseStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            flex: 16,
            child: Text(idCode,
                style: baseStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            flex: 20,
            child: Text(
              route,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: baseStyle.copyWith(
                color: header
                    ? scheme.onSurfaceVariant
                    : (warn ? kAdColor : null),
                fontWeight: warn && !header ? FontWeight.w700 : null,
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              flag,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: header
                    ? scheme.onSurfaceVariant
                    : (isNew ? kStockColor : kAdColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
