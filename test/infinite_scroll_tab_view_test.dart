import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_tab_view/infinite_scroll_tab_view.dart';
import 'package:infinite_scroll_tab_view/src/inner_infinite_scroll_tab_view.dart';

void main() {
  group(
    '''`calculateMoveIndexDistance` function should be return specified number distance correctly.''',
    () {
      test(
        'In plus direction.',
        () {
          expect(calculateMoveIndexDistance(0, 2, 10), 2);
          expect(calculateMoveIndexDistance(6, 9, 10), 3);
        },
      );

      test(
        'In minus direction.',
        () {
          expect(calculateMoveIndexDistance(9, 7, 10), -2);
          expect(calculateMoveIndexDistance(4, 1, 10), -3);
        },
      );

      test(
        'While overflow/underflow situation.',
        () {
          expect(calculateMoveIndexDistance(8, 2, 10), 4);
          expect(calculateMoveIndexDistance(1, 7, 10), -4);
        },
      );
    },
  );

  group(
    'InfiniteScrollTabView should be calculate tab sizes element expectedly.',
    () {
      testWidgets('On initialize.', (tester) async {
        final strings = ['A', 'BB', 'CCC', 'DDDD'];
        await tester.pumpWidget(
          MaterialApp(
            home: InfiniteScrollTabView(
              contentLength: strings.length,
              tabPadding: 4.0,
              tabBuilder: (index, _) => Text(
                strings[index],
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.normal),
              ),
              pageBuilder: (_, index, __) => Container(),
            ),
          ),
        );

        expect(find.text('A'), findsWidgets);

        final InnerInfiniteScrollTabViewState state =
            tester.state(find.byType(InnerInfiniteScrollTabView));

        final expectedSizes = [24, 40, 56, 72];
        final expectedTotal = expectedSizes.reduce((v, e) => v += e);

        // [16 + 8, 16 * 2 + 8, 16 * 3 + 8, 16 * 4 + 8]
        // {text size} * {text length} + {tab padding} * 2
        expect(state.tabTextSizes, expectedSizes);

        expect(state.tabSizesFromIndex, [0, 24, 64, 120]);

        final offsets = [
          Tween(
            begin: 0 + state.centeringOffset(0),
            end: 24 + state.centeringOffset(1),
          ),
          Tween(
            begin: 24 + state.centeringOffset(1),
            end: 64 + state.centeringOffset(2),
          ),
          Tween(
            begin: 64 + state.centeringOffset(2),
            end: 120 + state.centeringOffset(3),
          ),
          Tween(
            begin: 120 + state.centeringOffset(3),
            end: expectedTotal + state.centeringOffset(0),
          ),
        ];
        expect(state.tabOffsets[0].begin, offsets[0].begin);
        expect(state.tabOffsets[0].end, offsets[0].end);
        expect(state.tabOffsets[1].begin, offsets[1].begin);
        expect(state.tabOffsets[1].end, offsets[1].end);
        expect(state.tabOffsets.last.begin, offsets.last.begin);
        expect(state.tabOffsets.last.end, offsets.last.end);

        final tweens = [
          Tween(begin: 24, end: 40),
          Tween(begin: 40, end: 56),
          Tween(begin: 56, end: 72),
          Tween(begin: 72, end: 24),
        ];
        expect(state.tabSizeTweens[0].begin, tweens[0].begin);
        expect(state.tabSizeTweens[0].end, tweens[0].end);
        expect(state.tabSizeTweens[1].begin, tweens[1].begin);
        expect(state.tabSizeTweens[1].end, tweens[1].end);
        expect(state.tabSizeTweens.last.begin, tweens.last.begin);
        expect(state.tabSizeTweens.last.end, tweens.last.end);
      });

      testWidgets('On textScaleFactor changed.', (tester) async {
        final strings = ['A', 'BB', 'CCC', 'DDDD'];
        await tester.pumpWidget(
          MaterialApp(
            home: InfiniteScrollTabView(
              contentLength: strings.length,
              tabPadding: 4.0,
              tabBuilder: (index, _) => Text(
                strings[index],
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.normal),
              ),
              pageBuilder: (_, index, __) => Container(),
            ),
          ),
        );

        final InnerInfiniteScrollTabViewState state =
            tester.state(find.byType(InnerInfiniteScrollTabView));

        state.calculateTabBehaviorElements(const TextScaler.linear(1.5));

        final expectedSizes = [32.0, 56.0, 80.0, 104.0];

        expect(state.tabTextSizes, expectedSizes);
      });
    },
  );

  testWidgets(
    'Selected tab stays centered after the width changes.',
    (tester) async {
      final strings = ['A', 'BB', 'CCC', 'DDDD', 'EEEEE'];
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      Future<void> pumpWithWidth(double width) async {
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpWidget(
          MaterialApp(
            home: InfiniteScrollTabView(
              contentLength: strings.length,
              initialIndex: 2,
              tabBuilder: (index, _) => Text(
                strings[index],
                style: const TextStyle(fontSize: 16),
              ),
              pageBuilder: (_, index, __) => Text('page$index'),
            ),
          ),
        );
        await tester.pump();
      }

      bool isCentered(Finder finder, double width) =>
          finder.evaluate().any((element) {
            final box = element.renderObject;
            if (box is! RenderBox || !box.attached) {
              return false;
            }
            final center = box.localToGlobal(box.size.center(Offset.zero));
            return (center.dx - width / 2).abs() < 0.5;
          });

      await pumpWithWidth(390);
      expect(isCentered(find.text('CCC'), 390), isTrue);
      expect(isCentered(find.text('page2'), 390), isTrue);

      await pumpWithWidth(669);
      expect(isCentered(find.text('CCC'), 669), isTrue);
      expect(isCentered(find.text('page2'), 669), isTrue);
    },
  );

  group('When the width changes', () {
    const tabs = ['A', 'BB', 'CCC', 'DDDD', 'EEEEE'];
    late Set<int> builtPages;

    setUp(() => builtPages = {});

    Future<void> pumpWithWidth(WidgetTester tester, double width, {int initialIndex = 0}) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.reset);
      return tester.pumpWidget(
        MaterialApp(
          home: InfiniteScrollTabView(
            contentLength: tabs.length,
            initialIndex: initialIndex,
            tabBuilder: (index, _) => Text(tabs[index], style: const TextStyle(fontSize: 16)),
            pageBuilder: (_, index, __) {
              builtPages.add(index);
              return SizedBox.expand(child: Text('page$index'));
            },
          ),
        ),
      );
    }

    void expectSelected(WidgetTester tester, int index, double width) {
      final tabCenters = [
        for (final element in find.text(tabs[index]).evaluate())
          tester.getCenter(find.byElementPredicate((e) => e == element)).dx,
      ];
      expect(tabCenters, contains(closeTo(width / 2, 0.5)));
      expect(tester.getTopLeft(find.text('page$index').hitTestable()).dx, closeTo(0, 0.5));
    }

    testWidgets('the selected tab and page are aligned from the first frame without building other pages.', (
      tester,
    ) async {
      await pumpWithWidth(tester, 390, initialIndex: 3);
      builtPages.clear();

      for (final width in [867.0, 382.0, 669.0]) {
        await pumpWithWidth(tester, width);
        expectSelected(tester, 3, width);
      }

      expect(builtPages.difference({2, 3, 4}), isEmpty);
    });

    testWidgets('right after a tap, the tapped tab and its page are shown.', (tester) async {
      await pumpWithWidth(tester, 390, initialIndex: 1);
      await tester.tap(find.text('CCC').hitTestable().first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await pumpWithWidth(tester, 669);
      expectSelected(tester, 2, 669);
      await pumpWithWidth(tester, 867);
      await tester.pumpAndSettle();

      expectSelected(tester, 2, 867);
    });

    testWidgets('operations right after the change are not reverted.', (tester) async {
      await pumpWithWidth(tester, 390, initialIndex: 1);

      await pumpWithWidth(tester, 669);
      await tester.tap(find.text('CCC').hitTestable().first);
      await tester.pumpAndSettle();
      expectSelected(tester, 2, 669);

      await pumpWithWidth(tester, 390);
      await tester.drag(find.text('page2').hitTestable(), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expectSelected(tester, 3, 390);
    });

    testWidgets('a change during a swipe settles on the page selected at that time.', (tester) async {
      await pumpWithWidth(tester, 390, initialIndex: 1);
      final gesture = await tester.startGesture(const Offset(350, 400));
      await gesture.moveBy(const Offset(-30, 0));
      await gesture.moveBy(const Offset(-250, 0));
      await tester.pump();

      await pumpWithWidth(tester, 669);
      expectSelected(tester, 2, 669);
      await gesture.up();
      await tester.pumpAndSettle();

      expectSelected(tester, 2, 669);
    });

    testWidgets('a page reached by swiping backwards stays selected.', (tester) async {
      await pumpWithWidth(tester, 390);
      await tester.drag(find.text('page0'), const Offset(300, 0));
      await tester.pumpAndSettle();

      await pumpWithWidth(tester, 669);

      expectSelected(tester, 4, 669);
    });
  });

  testWidgets('Swiping back from the first page shows the last page.',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: InfiniteScrollTabView(
          contentLength: 3,
          tabBuilder: (index, _) => Text('tab$index'),
          pageBuilder: (_, index, __) => Text('page$index'),
        ),
      ),
    );

    await tester.drag(find.text('page0'), const Offset(300, 0));
    await tester.pumpAndSettle();

    final page = tester.getTopLeft(find.text('page2'));
    expect(page.dx, 0);
  });
}
