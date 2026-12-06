import 'package:deskmint/widgets/shortcut_grid.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('large shortcut grids only build nearby cards', (tester) async {
    final built = <int>{};
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CustomScrollView(
          slivers: [
            ShortcutGrid(
              count: 1000,
              itemBuilder: (context, index) {
                built.add(index);
                return Text('Shortcut $index');
              },
            ),
          ],
        ),
      ),
    );
    expect(find.text('Shortcut 0'), findsOneWidget);
    expect(built.length, lessThan(100));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(built.any((index) => index > 40), isTrue);
    expect(built.length, lessThan(250));
  });
}
