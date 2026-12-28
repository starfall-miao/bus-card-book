import 'package:flutter/material.dart';

/// 内容最大宽度约束（桌面端不无限拉伸）
class PageWidth extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const PageWidth({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
