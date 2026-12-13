/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    accessibility_test.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa widget tests: accessibility
// - Spoken timer text for screen readers
// - Tea button and cancel button semantics

import 'package:cuppa_mobile/common/accessibility.dart';
import 'package:cuppa_mobile/common/globals.dart';
import 'package:cuppa_mobile/data/provider.dart';
import 'package:cuppa_mobile/data/tea.dart';
import 'package:cuppa_mobile/pages/timer_page.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:showcaseview/showcaseview.dart';

import 'tea_test.dart' show makeTea;
import 'test_setup.dart';

void main() {
  setUp(() async {
    await setUpTestEnvironment();
    ShowcaseView.register();
    skipNotify = true;
  });

  testWidgets('Timer text is spoken in words', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(spokenTimer(context, 0), '0 sec.');
    expect(spokenTimer(context, 30), '30 sec.');
    expect(spokenTimer(context, 90), '1 min. 30 sec.');
    expect(spokenTimer(context, 3600), '1 hour');
    expect(spokenTimer(context, 7500), '2 hours 5 min.');
  });

  testWidgets('Tea buttons read as one labelled button', (tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final AppProvider provider = AppProvider()
      ..teaList = <Tea>[makeTea(id: 1, name: 'Green Tea', brewTime: 150)];

    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: provider,
        child: const MaterialApp(home: TimerWidget()),
      ),
    );
    await tester.pumpAndSettle();

    final String label =
        'Green Tea, 2 min. 30 sec., '
        '${provider.teaList.first.getTempDisplay(useCelsius: true)}';
    expect(find.bySemanticsLabel(label), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(label)),
      isSemantics(
        label: label,
        isButton: true,
        isEnabled: true,
        hasTapAction: true,
        hasLongPressAction: true,
      ),
    );

    // Once running, the cancel button names its tea
    provider
      ..activateTea(provider.teaList.first, 0, false)
      ..notifyTimerTick();
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Cancel, Green Tea')),
      isSemantics(isButton: true, hasTapAction: true),
    );

    semantics.dispose();
  });
}
