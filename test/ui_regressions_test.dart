import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wizard_scorekeeper/screens/home_screen.dart';
import 'package:wizard_scorekeeper/screens/new_game_screen.dart';
import 'package:wizard_scorekeeper/screens/scoring_screen.dart';
import 'package:wizard_scorekeeper/services/game_setup.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('starting dealer lists the entered player names', (
    WidgetTester tester,
  ) async {
    await pumpScreen(tester, const NewGameScreen());
    final names = <String>['Alice', 'Bob', 'Carol'];
    final nameFields = find.byType(TextFormField);

    for (var index = 0; index < names.length; index++) {
      await enterField(tester, nameFields.at(index), names[index]);
    }

    for (var index = 0; index < names.length; index++) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey('dealer-choice-$index')),
          matching: find.text(names[index]),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('validation errors keep bid and tricks inputs aligned', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: <String>['Alice', 'Bob', 'Carol']);
    await pumpScreen(tester, ScoringScreen(game: game));

    await tapKey(tester, 'next-round');

    final bidField = find.byKey(const ValueKey('bid-0-player-1'));
    final actualField = find.byKey(const ValueKey('actual-0-player-1'));
    await enterField(tester, bidField, '1');

    final bidInput = find.descendant(
      of: bidField,
      matching: find.byType(TextField),
    );
    final actualInput = find.descendant(
      of: actualField,
      matching: find.byType(TextField),
    );
    expect(tester.getTopLeft(bidInput).dy, tester.getTopLeft(actualInput).dy);
    expect(find.text('Required'), findsWidgets);
  });

  testWidgets('required and previous stay on one line on a phone', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = createGame(playerNames: <String>['Alice', 'Bob', 'Carol']);
    await pumpScreen(tester, ScoringScreen(game: game));

    await tapKey(tester, 'next-round');

    expect(tester.takeException(), isNull);
    _expectOneLine(tester, find.text('Previous'));
    final required = find.text('Required');
    expect(required, findsWidgets);
    for (final element in required.evaluate()) {
      _expectOneLine(tester, find.byWidget(element.widget));
    }
  });

  testWidgets('long player names do not overflow the scoring layout', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = createGame(
      playerNames: List.generate(6, (index) => 'Maximilian-Alexander $index'),
    );
    await pumpScreen(tester, ScoringScreen(game: game));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('main screens survive large accessibility text on a phone', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final game = createGame(
      playerNames: ['Alexandra', 'Benjamin', 'Charlotte', 'Dominic'],
    );

    await pumpScreen(tester, ScoringScreen(game: game));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await pumpScreen(tester, const NewGameScreen());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await pumpScreen(tester, const HomeScreen());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('About link shows icon, app details, email, and version', (
    WidgetTester tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Wizard Scorekeeper',
      packageName: 'com.wizardscorekeeper.wizard_scorekeeper',
      version: '1.2.0',
      buildNumber: '5',
      buildSignature: '',
    );
    await pumpScreen(tester, const HomeScreen());

    final aboutLink = find.byKey(const ValueKey('about-link'));
    await tester.ensureVisible(aboutLink);
    final aboutRect = tester.getRect(aboutLink);
    final scaffoldRect = tester.getRect(find.byType(Scaffold));
    expect(aboutRect.center.dy, greaterThan(scaffoldRect.center.dy));
    expect(scaffoldRect.bottom - aboutRect.bottom, lessThanOrEqualTo(32));
    await tester.tap(aboutLink);
    await tester.pumpAndSettle();

    expect(find.byType(AboutDialog), findsOneWidget);
    expect(find.byKey(const ValueKey('about-app-icon')), findsOneWidget);
    expect(find.text('Wizard Scorekeeper'), findsWidgets);
    expect(find.text('1.2.0'), findsOneWidget);
    expect(find.text('Contact: hummersoft@mailbox.org'), findsOneWidget);
  });
}

void _expectOneLine(WidgetTester tester, Finder finder) {
  expect(finder, findsOneWidget);
  final text = tester.widget<Text>(finder);
  final size = tester.getSize(finder);
  final style = text.style ?? DefaultTextStyle.of(tester.element(finder)).style;
  final painter = TextPainter(
    text: TextSpan(text: text.data, style: style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(tester.element(finder)),
  )..layout();
  expect(painter.computeLineMetrics().length, 1);
  expect(size.height, lessThan(painter.height * 1.5));
  expect(size.width + 1, greaterThanOrEqualTo(painter.width));
}
