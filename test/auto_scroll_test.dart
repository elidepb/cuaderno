import 'package:appflowy_editor/src/flutter/scrollable_helpers.dart'
    as appflowy_scroll;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('auto-scroll se detiene si el desplazamiento no puede avanzar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          children: const [SizedBox(height: 80, child: Text('corto'))],
        ),
      ),
    );

    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    final scroller = appflowy_scroll.EdgeDraggingAutoScroller(
      scrollable,
      velocityScalar: 0.15,
      animationDuration: Duration.zero,
    );
    final box = tester.renderObject<RenderBox>(find.byType(ListView));
    final target = Rect.fromCenter(
      center: Offset(box.size.width / 2, box.size.height - 8),
      width: 220,
      height: 220,
    );

    scroller.startAutoScrollIfNecessary(target, duration: Duration.zero);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));

    expect(scroller.scrolling, isFalse);
    expect(scrollable.position.pixels, 0);
  });

  testWidgets('el auto-scroll de un solo paso no se queda repitiendo', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ListView.builder(
          itemCount: 40,
          itemBuilder: (context, index) {
            return SizedBox(height: 80, child: Text('item $index'));
          },
        ),
      ),
    );

    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    final scroller = appflowy_scroll.EdgeDraggingAutoScroller(
      scrollable,
      velocityScalar: 0.15,
      animationDuration: Duration.zero,
    );
    final box = tester.renderObject<RenderBox>(find.byType(ListView));
    final target = Rect.fromCenter(
      center: Offset(box.size.width / 2, box.size.height - 8),
      width: 220,
      height: 220,
    );

    scroller.startAutoScrollIfNecessary(
      target,
      duration: Duration.zero,
      repeat: false,
    );
    await tester.pump();
    await tester.pump();

    expect(scroller.scrolling, isFalse);
    expect(scrollable.position.pixels, greaterThan(0));
  });
}
