import 'package:flutter/material.dart';

import 'theme.dart';

enum ExportScope { all, filtered }

/// 应用内通用对话框（替代系统原生 prompt/confirm）
class AppDialogs {
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String okText = '确定',
    bool danger = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message, style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: danger
                ? FilledButton.styleFrom(backgroundColor: kRetakeColor)
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(okText),
          ),
        ],
      ),
    );
    return result == true;
  }

  static Future<String?> input(
    BuildContext context, {
    required String title,
    required String message,
    String initial = '',
    String okText = '保存',
    String hint = '',
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => _InputDialog(
        title: title,
        message: message,
        initial: initial,
        okText: okText,
        hint: hint,
      ),
    );
  }

  /// 导出范围三选一：全部数据 / 仅筛选结果 / 取消
  static Future<ExportScope?> exportScope(
    BuildContext context, {
    required int filteredCount,
  }) {
    return showDialog<ExportScope>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('导出范围'),
        content: Text('当前处于筛选状态（$filteredCount 台），请选择导出范围：'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ExportScope.filtered),
            child: const Text('仅筛选结果'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ExportScope.all),
            child: const Text('全部数据'),
          ),
        ],
      ),
    );
  }

  static Future<String?> pickFromList(
    BuildContext context, {
    required String title,
    required List<String> items,
  }) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [
          for (final item in items)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, item),
              child: Text(item),
            ),
        ],
      ),
    );
  }
}

/// 文本输入对话框（控制器随对话框生命周期释放，避免路由退场时仍被引用）
class _InputDialog extends StatefulWidget {
  final String title;
  final String message;
  final String initial;
  final String okText;
  final String hint;

  const _InputDialog({
    required this.title,
    required this.message,
    required this.initial,
    required this.okText,
    required this.hint,
  });

  @override
  State<_InputDialog> createState() => _InputDialogState();
}

class _InputDialogState extends State<_InputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
    _controller.selection =
        TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(widget.message, style: const TextStyle(height: 1.5)),
            ),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(hintText: widget.hint),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(widget.okText),
        ),
      ],
    );
  }
}
