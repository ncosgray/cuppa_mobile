/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    alarm_service.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa system alarm service (iOS 26.1+ only)

import 'package:cuppa_mobile/common/colors.dart';

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Native method channel for iOS AlarmKit
const _channel = MethodChannel('cuppa_alarm');

// Service that schedules timer alerts as system alarms
class AlarmService {
  // Whether the OS supports alarms from apps
  Future<bool> checkAvailable() async {
    if (!Platform.isIOS) return false;
    return await _invoke<bool>('isAvailable') ?? false;
  }

  // Whether the user has declined to allow alarms
  Future<bool> isDenied() async => await _invoke<bool>('isDenied') ?? false;

  // Ask to allow alarms, if the user hasn't already chosen
  Future<bool> requestPermission() async =>
      await _invoke<bool>('requestAuthorization') ?? false;

  // Schedule or replace a timer's alarm, returning false if not allowed
  Future<bool> schedule(int id, String title, DateTime fireTime) async {
    if (!await requestPermission()) return false;

    try {
      await _channel.invokeMethod<void>('schedule', {
        'id': id,
        'title': title,
        'fireTime': fireTime.millisecondsSinceEpoch,
        'color': notifyColor.toARGB32(),
      });
      return true;
    } catch (e) {
      debugPrint('Alarm error: $e');
      return false;
    }
  }

  // Cancel or stop a timer's alarm
  Future<void> cancel(int id) => _invoke<void>('cancel', {'id': id});

  // Cancel pending alarms for all but the given timers
  Future<void> cancelInactive(List<int> activeIDs) =>
      _invoke<void>('cancelInactive', {'activeIDs': activeIDs});

  // Open OS settings for the app
  Future<void> openSettings() => _invoke<void>('openSettings');

  Future<T?> _invoke<T>(String method, [Map<String, dynamic>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } catch (e) {
      debugPrint('Alarm error: $e');
      return null;
    }
  }
}
