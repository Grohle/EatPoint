import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/presentation/widgets/kept_tabs.dart';

Widget _list(String tag) => ListView(
  children: [
    for (var i = 0; i < 60; i++) SizedBox(height: 80, child: Text('$tag $i')),
  ],
);

void main() {
  testWidgets(
    'every tab scrolls on its own, down and back up',
    (tester) async {
      var index = 0;
      late StateSetter setIndex;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, set) {
              setIndex = set;
              return Scaffold(
                body: KeptTabs(
                  index: index,
                  children: [_list('home'), _list('menu'), _list('you')],
                ),
              );
            },
          ),
        ),
      );

      // Home down and back up again.
      await tester.drag(find.text('home 2'), const Offset(0, -1500));
      await tester.pumpAndSettle();
      expect(find.text('home 0'), findsNothing);
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 3000),
        3000,
      );
      await tester.pumpAndSettle();
      expect(find.text('home 0'), findsOneWidget);

      // The Menu tab keeps its own place.
      setIndex(() => index = 1);
      await tester.pumpAndSettle();
      expect(find.text('menu 0'), findsOneWidget);
      await tester.drag(find.text('menu 2'), const Offset(0, -800));
      await tester.pumpAndSettle();
      setIndex(() => index = 0);
      await tester.pumpAndSettle();
      expect(find.text('home 0'), findsOneWidget);

      // No list shares a controller with another.
      final controllers = tester
          .widgetList<PrimaryScrollController>(
            find.byType(PrimaryScrollController),
          )
          .map((p) => p.controller)
          .whereType<ScrollController>()
          .where((c) => c.hasClients)
          .toList();
      for (final c in controllers) {
        expect(c.positions, hasLength(1));
      }
      expect(controllers.toSet(), hasLength(controllers.length));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
