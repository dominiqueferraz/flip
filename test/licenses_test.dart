import 'package:beam_blips/licenses.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final width in [390.0, 1024.0]) {
    testWidgets(
      'compact license header and package navigation at width $width',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 840);
        addTearDown(tester.view.reset);
        LicenseRegistry.addLicense(() async* {
          yield const LicenseEntryWithLineBreaks(['Alpha'], 'First notice');
          yield const LicenseEntryWithLineBreaks([
            'Alpha',
            'Beta',
          ], 'Shared notice');
        });
        addTearDown(LicenseRegistry.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => openGameLicenses(context),
                child: const Text('View licenses'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('View licenses'));
        await tester.pumpAndSettle();
        final title = find.text('Licenses');
        expect(tester.widget<Text>(title).style?.fontWeight, FontWeight.bold);
        expect(
          tester.getRect(find.text('Powered by Flutter')).top,
          tester.getRect(title).bottom,
        );
        await tester.tap(find.text('Beta'));
        await tester.pumpAndSettle();
        expect(find.text('Shared notice'), findsOneWidget);
        expect(find.text('First notice'), findsNothing);
        if (width == 390) {
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
        expect(title, findsOneWidget);
      },
    );
  }
}
