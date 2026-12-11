import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> openSuggestedLevel(
  WidgetTester tester, {
  String? book = 'Classic',
  bool autoLaunch = false,
}) async {
  if (book != null) {
    await tester.tap(find.text(book));
    await tester.pumpAndSettle();
  }
  for (var depth = 0; depth < 2; depth++) {
    await tester.tap(find.byKey(const ValueKey('opening-entry')));
    if (depth == 1 && autoLaunch) {
      await tester.pump();
    } else {
      await tester.pumpAndSettle();
    }
  }
}
