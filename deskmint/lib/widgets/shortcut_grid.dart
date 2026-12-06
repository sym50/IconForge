import 'package:flutter/widgets.dart';

/// Shared responsive layout for shortcut cards. SliverGrid builds only cards
/// near the viewport even when the Windows scan returns hundreds of entries.
class ShortcutGrid extends StatelessWidget {
  final int count;
  final IndexedWidgetBuilder itemBuilder;

  const ShortcutGrid({
    super.key,
    required this.count,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: (constraints.crossAxisExtent / 210).floor().clamp(
              1,
              4,
            ),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 74,
          ),
          itemCount: count,
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}
