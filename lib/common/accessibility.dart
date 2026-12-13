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

// Cuppa accessibility settings not exposed by Flutter
// - iOS Reduce Transparency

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
