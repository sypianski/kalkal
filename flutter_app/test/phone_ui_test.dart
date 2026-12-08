// Phone layout (< 601 px) behaviour from the TASK-1 / TASK-15 / TASK-16 UX rounds.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kalkal/main.dart';
import 'package:kalkal/ui/settings_screen.dart';
import 'package:kalkal/ui/tokens.dart';
import 'package:kalkal/state/display.dart';
import 'package:kalkal/state/prefs.dart';

Future<void> boot(WidgetTester t,
    {Map<String, Object> prefs = const {}, bool eink = false}) async {
  SharedPreferences.setMockInitialValues({'kalkal-lang': 'en', ...prefs});
  await Prefs.init();
  await DisplayMode.init(detect: () async => eink);
  addTearDown(() => DisplayMode.apply(false));
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(const KalkalApp());
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('settings: favourites, other calendars and copy format', (t) async {
    await boot(t);
    await t.tap(find.text('More'));
    await t.pumpAndSettle();
    await t.tap(find.text('SETTINGS').last);
    await t.pumpAndSettle();
    final list = find
        .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable))
        .first;
    Future<void> tapText(String text) async {
      await t.scrollUntilVisible(find.text(text), 120, scrollable: list);
      await t.pumpAndSettle();
      await t.tap(find.text(text));
      await t.pumpAndSettle();
    }

    await tapText('Double date');
    expect(Prefs.instance.copyMode, 'dual');
    await tapText('Favourite calendars');
    await tapText('Coptic');
    expect(Prefs.instance.favCals, ['coptic']);
    await tapText('Favourite calendars');
    await tapText('Other contemporaneous calendars');
    await tapText('Hebrew');
    expect(Prefs.instance.contextCals, isNot(contains('hebrew')));
    expect(t.takeException(), isNull);
  });

  testWidgets('saved default pair opens the converter and can be toggled',
      (t) async {
    await boot(t, prefs: {
      'kalkal-from-cal': 'coptic',
      'kalkal-default-pair': '{"from":"julian","to":"hijri"}',
    });
    final saved = find.text('Default calendars');
    expect(saved, findsOneWidget);
    await t.ensureVisible(saved);
    await t.pump();
    await t.tap(saved);
    await t.pump();
    expect(Prefs.instance.defaultPair, isNull);
    await t.tap(find.text('Save as default'));
    await t.pump();
    expect(Prefs.instance.defaultPair, (from: 'julian', to: 'hijri'));
  });

  testWidgets('broken default pair falls back to the last source calendar',
      (t) async {
    await boot(t, prefs: {
      'kalkal-default-pair': '{"from":"nope","to":"hijri"}',
    });
    expect(Prefs.instance.defaultPair, isNull);
    expect(find.text('Save as default'), findsOneWidget);
  });

  testWidgets('convert folds the form into the result card, Change unfolds it',
      (t) async {
    await boot(t);
    expect(find.text('CONVERT'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '1445');
    await t.tap(find.text('CONVERT'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('CONVERT'), findsNothing);
    expect(find.textContaining('CHANGE'), findsOneWidget);
    await t.tap(find.textContaining('CHANGE'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('CONVERT'), findsOneWidget);
  });

  testWidgets('More tab opens a sheet that leads to Settings', (t) async {
    await boot(t);
    await t.tap(find.text('More'));
    await t.pumpAndSettle();
    expect(find.text('METHODOLOGY'), findsOneWidget);
    await t.tap(find.text('SETTINGS').last);
    await t.pumpAndSettle();
    // Settings on the phone: page title, one row per variant group.
    expect(find.text('SETTINGS'), findsWidgets);
    expect(find.text('Hijri'), findsWidgets);
  });

  testWidgets('picked calendars show up under "Recent"', (t) async {
    await boot(t);
    expect(Prefs.instance.recentCals, isEmpty);
    await t.tap(find.text('Hijri').first);
    await t.pumpAndSettle();
    expect(find.text('RECENT'), findsNothing);
    await t.tap(find.text('Julian').last);
    await t.pumpAndSettle();
    expect(Prefs.instance.recentCals, ['julian']);
    await t.tap(find.text('Julian').first);
    await t.pumpAndSettle();
    expect(find.text('RECENT'), findsOneWidget);
  });

  // TASK-15: result screen on the phone.
  String hist(Map<String, Object?> e) => jsonEncode([
        {'fromCal': 'hijri', 'toCal': 'gregorian', 'ts': 1, ...e}
      ]);

  Future<void> openFromHistory(WidgetTester t, String entryText) async {
    await t.tap(find.textContaining(entryText));
    await t.pump(const Duration(milliseconds: 500));
  }

  testWidgets('day result: one card, source once, Other list open (TASK-16)',
      (t) async {
    t.view.physicalSize = const Size(390, 1600);
    await boot(t, prefs: {
      'kalkal-history': hist({'year': 1445, 'month': 9, 'day': 10})
    });
    t.view.physicalSize = const Size(390, 1600);
    await openFromHistory(t, 'Ram');
    // The card opens with the source (caption + date) and the CHANGE button.
    expect(find.textContaining('FROM'), findsOneWidget);
    expect(find.textContaining('TO · AD'), findsOneWidget);
    // The source date is stated once and is 18 px, not the old 12.5 px line.
    final src = find.textContaining('1445 AH');
    expect(src, findsOneWidget);
    expect(t.widget<Text>(src).style!.fontSize, 18);
    expect(find.textContaining('←'), findsNothing);
    // Result: "20 March" and the year with its AD tag on the black block.
    expect(find.text('20 March'), findsOneWidget);
    expect(find.text('2024'), findsOneWidget);
    // Other calendars sit open under a heading, without a tab bar.
    expect(find.text('OTHER CONTEMPORANEOUS CALENDARS'), findsOneWidget);
    expect(find.text('HEBREW'), findsOneWidget);
    expect(find.text('10 Adar II'), findsOneWidget);
    expect(find.text('OTHER'), findsNothing);
    // Astro and History are collapsed rows; opening one shows its body.
    expect(find.text('ASTRO'), findsOneWidget);
    expect(find.text('Waxing Moon'), findsNothing);
    await t.tap(find.text('ASTRO'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Pisces'), findsOneWidget);
    expect(find.text('HISTORY'), findsOneWidget);
  });

  testWidgets('copy: one button, the arrow opens a "Copy as" sheet',
      (t) async {
    await boot(t, prefs: {
      'kalkal-history': hist({'year': 1445, 'month': 9, 'day': 10})
    });
    String? clip;
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clip = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await openFromHistory(t, 'Ram');
    expect(find.text('COPY'), findsOneWidget);
    expect(find.text('1445/2024'), findsNothing);
    await t.tap(find.text('▾').last);
    await t.pumpAndSettle();
    expect(find.text('COPY AS'), findsOneWidget);
    expect(find.text('1445/2024'), findsOneWidget);
    await t.tap(find.text('1445/2024'));
    await t.pumpAndSettle();
    expect(find.text('COPY AS'), findsNothing);
    expect(clip, '1445/2024');
    // The main button copies the full date and flashes "Copied!".
    await t.pump(const Duration(milliseconds: 1300));
    await t.tap(find.text('COPY'));
    await t.pump(const Duration(milliseconds: 100));
    expect(clip, '20 March 2024');
    expect(find.text('COPIED!'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 1300));
    expect(find.text('COPIED!'), findsNothing);
  });

  testWidgets('year result: years only, months in a row that opens', (t) async {
    t.view.physicalSize = const Size(390, 1800);
    await boot(t, prefs: {'kalkal-history': hist({'year': 1445})});
    t.view.physicalSize = const Size(390, 1800);
    await openFromHistory(t, '1445 AH');
    // Only the two years — no equation and no full span line.
    expect(find.text('2023'), findsOneWidget);
    expect(find.text('2024'), findsOneWidget);
    expect(find.textContaining('1445 AH = '), findsNothing);
    expect(find.textContaining('July 2023 – '), findsNothing);
    // End year starts at the left edge of its column.
    final y1 = t.getTopLeft(find.text('2023')).dx;
    final y2 = t.getTopLeft(find.text('2024')).dx;
    expect(y2 > y1, isTrue);
    // Months are a collapsed row; open it for the groups.
    expect(find.textContaining('14 December – 11 January 2024'), findsNothing);
    await t.tap(find.text('MONTHS'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('2023'), findsWidgets);
    expect(find.textContaining('14 December – 11 January 2024'), findsOneWidget);
  });

  testWidgets('e-ink: a detected e-ink screen turns the black-and-white frame on',
      (t) async {
    t.view.physicalSize = const Size(390, 1800);
    await boot(t, eink: true, prefs: {
      'kalkal-history': hist({'year': 1445, 'month': 9, 'day': 10}),
    });
    t.view.physicalSize = const Size(390, 1800);
    expect(DisplayMode.eink.value, isTrue);
    expect(find.byType(EinkFrame), findsOneWidget);
    // Text is 25% larger and the result still lays out without overflow.
    final scale = MediaQuery.of(t.element(find.byType(Scaffold).first)).textScaler;
    expect(scale.scale(10), 12.5);
    await openFromHistory(t, 'Ram');
    expect(find.text('20 March'), findsOneWidget);
    expect(t.takeException(), isNull);
    // The binding checks timeDilation before tear-downs run.
    DisplayMode.apply(false);
  });

  testWidgets('e-ink: a stored pick overrides detection', (t) async {
    await boot(t, prefs: {'kalkal-display': 'eink'});
    expect(DisplayMode.eink.value, isTrue);
    expect(find.byType(EinkFrame), findsOneWidget);
    DisplayMode.apply(false);
  });

  testWidgets('settings: "E-ink?" unfolds Automatic / Standard / E-ink',
      (t) async {
    t.view.physicalSize = const Size(390, 1400);
    await boot(t);
    t.view.physicalSize = const Size(390, 1400);
    await t.tap(find.text('More'));
    await t.pumpAndSettle();
    await t.tap(find.text('SETTINGS').last);
    await t.pumpAndSettle();
    expect(find.text('E-ink'), findsNothing);
    await t.tap(find.text('E-ink?'));
    await t.pump();
    expect(find.text('No e-ink screen detected on this device.'), findsOneWidget);
    await t.tap(find.text('E-ink'));
    await t.pump();
    expect(DisplayMode.eink.value, isTrue);
    expect(Prefs.instance.displayChoice, 'eink');
    await t.tap(find.text('Automatic'));
    await t.pump();
    expect(DisplayMode.eink.value, isFalse);
    expect(Prefs.instance.displayChoice, isNull);
    await t.tap(find.text('Standard'));
    await t.pump();
    expect(Prefs.instance.displayChoice, 'normal');
  });

  testWidgets('settings: one-line variant rows; variants reset to defaults',
      (t) async {
    await boot(t, prefs: {'kalkal-seleucid-variant': 'Babylonian'});
    await t.tap(find.text('More'));
    await t.pumpAndSettle();
    await t.tap(find.text('SETTINGS').last);
    await t.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Seleucid'), findsOneWidget);
    expect(find.text('Babylonian'), findsOneWidget);
    await t.tap(find.text('Restore default variants'));
    await t.pump();
    expect(Prefs.instance.variantFor('seleucid'), 'Macedonian');
    expect(find.text('Macedonian'), findsOneWidget);
    expect(find.text('Restore default variants'), findsNothing);
    // The sheet marks the factory default.
    await t.tap(find.text('Hijri'));
    await t.pumpAndSettle();
    expect(find.text('DEFAULT'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('recentCals keeps 3, newest first, no duplicates', () async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
    for (final id in ['coptic', 'hebrew', 'julian', 'coptic', 'hijri']) {
      Prefs.instance.pushRecentCal(id);
    }
    expect(Prefs.instance.recentCals, ['hijri', 'coptic', 'julian']);
  });
}
