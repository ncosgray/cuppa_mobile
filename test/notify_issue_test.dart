/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    notify_issue_test.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa unit tests: notification issue checks
// - No iOS warning before permission has been requested
// - No Android warning before permission has been requested
// - Silent default suppressing the muted channel warning on Android
// - Android channel choice and muted warning when ringing like an alarm
// - iOS alarm permission replacing notification checks when alarms are in use

import 'package:cuppa_mobile/common/constants.dart';
import 'package:cuppa_mobile/common/globals.dart';
import 'package:cuppa_mobile/common/local_notifications.dart';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_setup.dart';

const MethodChannel _notifyChannel = MethodChannel('cuppa_notifications');
const MethodChannel _alarmChannel = MethodChannel('cuppa_alarm');

void main() {
  setUp(() async {
    await setUpTestEnvironment();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(_notifyChannel, null)
      ..setMockMethodCallHandler(_alarmChannel, null);
    hasAlarmKit = false;
  });

  test('no iOS warning before permission has been requested', () async {
    // Sound and Time Sensitive read as unsupported until permission is asked
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          _notifyChannel,
          (MethodCall call) async => {
            'status': 'notDetermined',
            'soundEnabled': false,
            'timeSensitiveEnabled': false,
          },
        );
    expect(await checkNotifyIssueIOS(), isNull);
  });

  test('no Android warning before permission has been requested', () {
    // Android 13+ reports notifications disabled until permission is asked
    expect(notifyIssueAndroid(enabled: false, channels: []), isNull);
  });

  test('silent default ignores Android muted channel but not disabled', () {
    const AndroidNotificationChannel mutedChannel = .new(
      notifyChannel,
      'Timer notifications',
      playSound: false,
    );
    expect(
      notifyIssueAndroid(enabled: true, channels: [mutedChannel], silent: true),
      isNull,
    );
    expect(
      notifyIssueAndroid(
        enabled: false,
        channels: [mutedChannel],
        silent: true,
      ),
      NotifyIssue.disabled,
    );
  });

  test('silent overrides alarm when choosing the Android channel', () {
    expect(notifyChannelID(silent: false, alarm: false), notifyChannel);
    expect(notifyChannelID(silent: false, alarm: true), notifyChannelAlarm);
    expect(notifyChannelID(silent: true, alarm: false), notifyChannelSilent);
    expect(notifyChannelID(silent: true, alarm: true), notifyChannelSilent);
  });

  test('Android muted warning checks the channel in use', () {
    const List<AndroidNotificationChannel> channels = [
      .new(notifyChannel, 'Timer notifications', importance: .high),
      .new(
        notifyChannelAlarm,
        'Alarm notifications',
        importance: .high,
        playSound: false,
      ),
    ];
    expect(notifyIssueAndroid(enabled: true, channels: channels), isNull);
    expect(
      notifyIssueAndroid(enabled: true, channels: channels, alarm: true),
      NotifyIssue.muted,
    );
  });

  test('iOS alarm permission replaces notification checks', () async {
    bool alarmsDenied = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        _notifyChannel,
        (MethodCall call) async => {
          'status': 'authorized',
          'soundEnabled': false,
          'timeSensitiveEnabled': true,
        },
      )
      ..setMockMethodCallHandler(
        _alarmChannel,
        (MethodCall call) async => alarmsDenied,
      );

    // The setting has no effect without AlarmKit
    expect(await checkNotifyIssueIOS(alarm: true), NotifyIssue.muted);

    hasAlarmKit = true;
    expect(await checkNotifyIssueIOS(alarm: true), isNull);
    expect(await checkNotifyIssueIOS(), NotifyIssue.muted);

    alarmsDenied = true;
    expect(await checkNotifyIssueIOS(alarm: true), NotifyIssue.alarmsDisabled);
    expect(await checkNotifyIssueIOS(alarm: true, silent: true), isNull);
  });
}
