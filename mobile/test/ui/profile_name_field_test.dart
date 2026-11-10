import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/rush_audio.dart';
import 'package:puzzlerush/state/profile_controller.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';

void main() {
  testWidgets('display name uses a placeholder and still saves locally', (
    tester,
  ) async {
    final profile = ProfileController.memory();
    await profile.load();
    addTearDown(profile.dispose);
    await tester.pumpWidget(
      PuzzleRushApp(
        profileController: profile,
        audio: RushAudio(_SilentAudio()),
      ),
    );
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'A local nickname on this device. It is not your account username.',
      ),
      findsNothing,
    );
    expect(find.text('Enter your display name'), findsOneWidget);
    expect(find.text('Playing as a guest'), findsOneWidget);
    expect(find.text('Guest'), findsWidgets);
    expect(find.text('Save name'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Nova');
    await tester.ensureVisible(find.text('Save name'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Save name'));
    await tester.pumpAndSettle();

    expect(profile.stats.displayName, 'Nova');
    expect(find.text('Nova'), findsWidgets);
    expect(find.text('Playing as a guest'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.ensureVisible(find.text('Save name'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Save name'));
    await tester.pumpAndSettle();
    expect(profile.stats.displayName, 'Guest');
  });
}

class _SilentAudio implements RushAudioBackend {
  @override
  Future<void> pauseMusic() async {}

  @override
  Future<void> playEffect(String asset) async {}

  @override
  Future<void> playMusic(String asset, {required double volume}) async {}

  @override
  Future<void> resumeMusic() async {}

  @override
  Future<void> stopMusic() async {}
}
