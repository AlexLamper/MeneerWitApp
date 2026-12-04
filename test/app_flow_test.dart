import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:meneer_wit/data/word_repository.dart';
import 'package:meneer_wit/game/game_controller.dart';
import 'package:meneer_wit/models/game_models.dart';
import 'package:meneer_wit/monetization/monetization.dart';
import 'package:meneer_wit/screens/game_screen.dart';
import 'package:meneer_wit/screens/home_screen.dart';
import 'package:meneer_wit/storage/app_storage.dart';
import 'package:meneer_wit/theme.dart';

/// Pumps a fixed number of frames instead of `pumpAndSettle`, so looping
/// animations can never stall the test.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Records ad requests and offers the purchase, without touching a store.
class _FakeMonetization extends Monetization {
  int adsShown = 0;

  @override
  bool get canPurchase => !adsRemoved;

  @override
  Future<void> showAfterGameAd() async {
    if (!adsRemoved) adsShown++;
  }

  int games = 0;

  @override
  bool registerGameEndAndShouldOffer() => !adsRemoved && (games++) % 5 == 0;
}

Future<void> _pumpApp(
  WidgetTester tester, {
  Monetization? monetization,
  Widget home = const HomeScreen(),
  void Function(GameController)? setup,
}) async {
  SharedPreferences.setMockInitialValues(
      {'meneerwit_leaderboard_consent': true});
  await tester.runAsync(WordRepository.instance.load);
  final appState = await AppState.create();
  final controller = GameController(appState);
  setup?.call(controller);
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: controller),
        ChangeNotifierProvider<Monetization>.value(
            value: monetization ?? Monetization()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: home,
      ),
    ),
  );
  await _settle(tester);
}

void main() {
  testWidgets('home shows brand and main actions', (tester) async {
    await _pumpApp(tester);
    expect(find.text('Speel Nu'), findsOneWidget);
    expect(find.text('REGELS'), findsOneWidget);
    expect(find.text('UITLEG'), findsOneWidget);
    expect(find.text('RANGLIJST'), findsOneWidget);
  });

  testWidgets('setup -> name entry -> card reveal flow', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Speel Nu'));
    await _settle(tester);

    // Config screen with role rows and the start button.
    expect(find.text('Spelconfiguratie'), findsOneWidget);
    expect(find.text('Burgers'), findsOneWidget);
    await tester.tap(find.text('Start spel'));
    await _settle(tester);

    // Pass-and-play: first player enters a name.
    expect(find.text('Geef de telefoon aan'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Anna');
    await tester.tap(find.text('Bekijk kaart'));
    await _settle(tester);

    expect(find.text('Tik om te onthullen'), findsOneWidget);
    await tester.tap(find.text('Tik om te onthullen'));
    await _settle(tester);
    expect(find.text('Verberg & geef door'), findsOneWidget);

    await tester.tap(find.text('Verberg & geef door'));
    await _settle(tester);

    // Second player can't reuse Anna's name.
    await tester.enterText(find.byType(TextField), 'anna');
    await tester.tap(find.text('Bekijk kaart'));
    await _settle(tester);
    expect(find.textContaining('al gekozen'), findsOneWidget);
    expect(find.text('Tik om te onthullen'), findsNothing);
  });

  testWidgets('rules and leaderboard screens render', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('REGELS'));
    await _settle(tester);
    expect(find.textContaining('misleiding en deductie'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await _settle(tester);

    await tester.tap(find.text('RANGLIJST'));
    await _settle(tester);
    expect(find.text('Nog geen scores.'), findsOneWidget);
  });

  testWidgets('home offers removing ads when the store has the product',
      (tester) async {
    await _pumpApp(tester, monetization: _FakeMonetization());
    expect(find.textContaining('Nooit meer advertenties'), findsOneWidget);
    expect(find.text('Speelt offline'), findsOneWidget);

    await tester.tap(find.textContaining('Nooit meer advertenties'));
    await _settle(tester);
    expect(find.text('Koop voor €1,99'), findsOneWidget);
    expect(find.text('Aankoop herstellen'), findsOneWidget);
  });

  testWidgets('home hides the offer once ads are removed', (tester) async {
    await _pumpApp(tester,
        monetization: _FakeMonetization()..setAdsRemoved(true));
    expect(find.textContaining('Nooit meer advertenties'), findsNothing);
    expect(find.text('Zonder advertenties'), findsOneWidget);
  });

  for (final removed in [false, true]) {
    testWidgets('game over continues ${removed ? 'without' : 'after'} an ad',
        (tester) async {
      final m = _FakeMonetization()..setAdsRemoved(removed);
      await _pumpApp(
        tester,
        monetization: m,
        home: const GameScreen(),
        setup: (c) {
          c.startGame(
            names: ['A', 'B', 'C', 'D'],
            gameSettings: GameSettings(undercoverCount: 1, useCustomWords: true),
            custom: const [WordPair('Pizza', 'Pasta')],
          );
          c.winner = Winner.burgers;
          c.phase = GamePhase.gameOver;
        },
      );
      expect(find.text('Opnieuw spelen'), findsOneWidget);
      expect(find.textContaining('Geen advertenties meer?'),
          removed ? findsNothing : findsOneWidget);

      await tester.tap(find.text('Opnieuw spelen'));
      await _settle(tester);
      expect(m.adsShown, removed ? 0 : 1);
      // First game: the one-time "remove ads" pop-up follows the ad.
      expect(find.text('Genoeg van advertenties?'),
          removed ? findsNothing : findsOneWidget);
      if (!removed) {
        await tester.tap(find.text('Misschien later'));
        await _settle(tester);
      }
      expect(find.text('Opnieuw spelen'), findsNothing);
    });
  }
}
