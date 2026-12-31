/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    accessibility.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa accessibility helpers
// - iOS Reduce Transparency, which Flutter does not expose
// - Screen reader labels and announcements for timers

import 'package:cuppa_mobile/common/helpers.dart';
import 'package:cuppa_mobile/data/localization.dart';
import 'package:cuppa_mobile/data/tea.dart';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

// Native method channel for accessibility settings
const _accessibilityChannel = MethodChannel('cuppa_accessibility');

// iOS Reduce Transparency setting, kept current by the native side
final ValueNotifier<bool> reduceTransparency = ValueNotifier(false);

// Read the initial setting and listen for changes
Future<void> initializeAccessibility() async {
  _accessibilityChannel.setMethodCallHandler((call) async {
    if (call.method == 'reduceTransparencyChanged') {
      reduceTransparency.value = call.arguments == true;
    }
  });

  try {
    reduceTransparency.value =
        await _accessibilityChannel.invokeMethod<bool>(
          'getReduceTransparency',
        ) ??
        false;
  } catch (e) {
    debugPrint('Accessibility check error: $e');
  }
}

// Time in words, since screen readers read m:ss as a clock time
String spokenTimer(BuildContext context, int s) {
  // Cupertino's timer picker labels carry each locale's plural rules
  final CupertinoLocalizations l = CupertinoLocalizations.of(context);
  final int hrs = s ~/ 3600;
  final int mins = s ~/ 60 % 60;
  final int secs = s % 60;
  final List<String?> labels = [
    if (hrs > 0)
      _spokenUnit(l.timerPickerHour(hrs), l.timerPickerHourLabel(hrs)),
    if (mins > 0)
      _spokenUnit(l.timerPickerMinute(mins), l.timerPickerMinuteLabel(mins)),
    if (secs > 0 || s == 0)
      _spokenUnit(l.timerPickerSecond(secs), l.timerPickerSecondLabel(secs)),
  ];
  if (s >= 86400 || labels.contains(null)) return formatTimer(s);
  return labels.join(' ');
}

String? _spokenUnit(String value, String? label) =>
    label == null ? null : '$value $label';

// Screen reader label for a running timer
String timerRemainingLabel(BuildContext context, String teaName, int s) =>
    AppString.timer_remaining.translate(
      teaName: teaName,
      timeRemaining: spokenTimer(context, s),
    );

// Tell screen readers a timer has started, since focus stays on the button
void announceTimerStart(BuildContext context, Tea tea) {
  SemanticsService.sendAnnouncement(
    View.of(context),
    timerRemainingLabel(context, tea.name, tea.brewTimeRemaining),
    Directionality.of(context),
  );
}
