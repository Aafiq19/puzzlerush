import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/core/theme/app_colors.dart';
import 'package:puzzlerush/core/theme/app_theme.dart';
import 'package:puzzlerush/ui/widgets/danger_button.dart';
import 'package:puzzlerush/ui/widgets/empty_state.dart';
import 'package:puzzlerush/ui/widgets/rush_card.dart';
import 'package:puzzlerush/ui/widgets/rush_nav_card.dart';
import 'package:puzzlerush/ui/widgets/stat_card.dart';

Widget _app(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: child),
  );
}

DecoratedBox _box(WidgetTester tester, Finder of) {
  return tester.widget<DecoratedBox>(
    find.descendant(of: of, matching: find.byType(DecoratedBox)).first,
  );
}

void main() {
  testWidgets('RushCard defaults to a white surface', (tester) async {
    await tester.pumpWidget(_app(const RushCard(child: Text('Hello'))));
    final decoration =
        _box(tester, find.byType(RushCard)).decoration as BoxDecoration;
    expect(decoration.color, AppColors.surface);
    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('RushCard applies semantic fills', (tester) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            RushCard(tone: RushCardTone.info, child: Text('info')),
            RushCard(tone: RushCardTone.danger, child: Text('danger')),
            RushCard(tone: RushCardTone.reward, child: Text('reward')),
          ],
        ),
      ),
    );
    final info =
        _box(tester, find.widgetWithText(RushCard, 'info')).decoration
            as BoxDecoration;
    final danger =
        _box(tester, find.widgetWithText(RushCard, 'danger')).decoration
            as BoxDecoration;
    final reward =
        _box(tester, find.widgetWithText(RushCard, 'reward')).decoration
            as BoxDecoration;
    expect(info.color, AppColors.infoSoft);
    expect(danger.color, AppColors.errorSoft);
    expect(reward.color, AppColors.rewardSoft);
  });

  testWidgets('RushCard selected state uses a primary border', (tester) async {
    await tester.pumpWidget(
      _app(const RushCard(selected: true, child: Text('picked'))),
    );
    final decoration =
        _box(tester, find.byType(RushCard)).decoration as BoxDecoration;
    expect(decoration.border?.top.color, AppColors.primary);
    expect(decoration.border?.top.width, 2);
  });

  testWidgets('RushCard onTap is a button and fires the callback', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        RushCard(
          semanticLabel: 'Open item',
          onTap: () => taps += 1,
          child: const Text('Go'),
        ),
      ),
    );
    expect(tester.getSemantics(find.byType(RushCard)).label, 'Open item');
    await tester.tap(find.text('Go'));
    expect(taps, 1);
  });

  testWidgets('RushNavCard invokes onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        RushNavCard(
          title: 'Leaderboard',
          subtitle: 'See global ranks',
          icon: Icons.emoji_events_rounded,
          tone: RushCardTone.reward,
          onTap: () => taps += 1,
        ),
      ),
    );
    expect(find.text('Leaderboard'), findsOneWidget);
    expect(find.text('See global ranks'), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.emoji_events_rounded)).color,
      AppColors.gold,
    );
    await tester.tap(find.text('Leaderboard'));
    expect(taps, 1);
  });

  testWidgets('DangerButton uses error styling and calls onPressed', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(DangerButton(label: 'Sign out', onPressed: () => taps += 1)),
    );
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.style?.backgroundColor?.resolve({}), AppColors.errorSoft);
    expect(button.style?.foregroundColor?.resolve({}), AppColors.error);
    await tester.tap(find.text('Sign out'));
    expect(taps, 1);
  });

  testWidgets('StatCard still shows value and label', (tester) async {
    await tester.pumpWidget(
      _app(
        const Row(
          children: [StatCard(value: '825', label: 'Best score')],
        ),
      ),
    );
    expect(find.text('825'), findsOneWidget);
    expect(find.text('Best score'), findsOneWidget);
    expect(find.byType(RushCard), findsOneWidget);
  });

  testWidgets('ExploreTile keeps label and tap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(ExploreTile(label: 'My Progress', onTap: () => taps += 1)),
    );
    expect(find.text('My Progress'), findsOneWidget);
    await tester.tap(find.text('My Progress'));
    expect(taps, 1);
  });

  testWidgets('ErrorBanner uses danger tone and error copy colour', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const ErrorBanner(message: 'Could not load')));
    expect(find.text('Could not load'), findsOneWidget);
    final text = tester.widget<Text>(find.text('Could not load'));
    expect(text.style?.color, AppColors.error);
    final decoration =
        _box(tester, find.byType(ErrorBanner)).decoration as BoxDecoration;
    expect(decoration.color, AppColors.errorSoft);
  });
}
