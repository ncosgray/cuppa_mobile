/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    prefs_page_test.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa widget tests: Settings page
// - Notification settings link hidden only while iOS alarms replace notifications

import 'package:cuppa_mobile/common/globals.dart';
import 'package:cuppa_mobile/data/localization.dart';
import 'package:cuppa_mobile/data/provider.dart';
import 'package:cuppa_mobile/pages/prefs_page.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'test_setup.dart';

void main() {
  late AppProvider provider;

  setUp(() async {
    await setUpTestEnvironment();
    skipNotify = true;
    provider = AppProvider();
  });

  tearDown(() {
    skipNotify = false;
    hasAlarmKit = false;
    hasNotifyChannelSettings = false;
  });

  Future<void> pumpSettings(WidgetTester tester) async {
    // Wide enough to show the settings column
    tester.view
      ..physicalSize = const Size(1200, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: provider,
        child: const MaterialApp(home: PrefsWidget()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('notification link is hidden while using iOS alarms', (
    tester,
  ) async {
    hasAlarmKit = true;
    await pumpSettings(tester);
    final Finder link = find.text(AppString.prefs_notifications.translate());
    expect(find.text(AppString.prefs_alarm_notify.translate()), findsOneWidget);
    expect(link, findsOneWidget);

    provider.alarmNotify = true;
    await tester.pumpAndSettle();
    expect(link, findsNothing);

    // Timers that start silent use notifications
    provider.silentDefault = true;
    await tester.pumpAndSettle();
    expect(link, findsOneWidget);
  });

  testWidgets('notification link stays when Android rings like an alarm', (
    tester,
  ) async {
    hasNotifyChannelSettings = true;
    provider.alarmNotify = true;
    await pumpSettings(tester);
    expect(
      find.text(AppString.prefs_notifications.translate()),
      findsOneWidget,
    );
  });
}
