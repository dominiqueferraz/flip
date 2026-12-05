import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> openSuggestedLevel(
  WidgetTester tester, {
  String? book = 'Classic',
}) async {
  if (book != null) {
    await tester.tap(find.text(book));
    await tester.pumpAndSettle();
  }
  // Tap the chapter and level at their opening scroll positions, away from
  // the independently interactive star details at the right of a row.
  for (var depth = 0; depth < 2; depth++) {
    final entry = find.byKey(const ValueKey('opening-entry'));
    final rect = tester.getRect(entry);
    await tester.tapAt(
      rect.topLeft + Offset(rect.width * .22, rect.height * .35),
    );
    await tester.pumpAndSettle();
  }
}
