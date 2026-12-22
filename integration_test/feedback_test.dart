import 'package:beam_blips/main.dart' as game;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('feedback switches are shared across editions', (tester) async {
    const icons = MethodChannel('beam_blips/app_icon');
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      icons,
      (_) async => null,
    );
    addTearDown(
      () =>
          binding.defaultBinaryMessenger.setMockMethodCallHandler(icons, null),
    );
    SharedPreferences.setMockInitialValues({
      'playStyle': 'zen',
      'sound.zen': true,
      'sound.pocket': false,
      'music.zen': false,
    });
    await game.main();
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('sound'), false);
    expect(prefs.getBool('music'), false);

    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Settings');
    await tap('Sound effects');
    await tap('Haptics');
    expect(prefs.getBool('sound'), true);
    expect(prefs.getBool('haptics'), false);
    await tap('Sunday Ink');
    await tap('Haptics');
    expect(prefs.getBool('haptics'), true);
    await tap('Sound effects');
    expect(prefs.getBool('sound'), false);
    await tap('Music');
    await tap('Play chapter music');
    expect(prefs.getBool('music'), true);
  });
}
