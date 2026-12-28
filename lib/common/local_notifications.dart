/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    local_notifications.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa local notifications

import 'package:cuppa_mobile/common/colors.dart';
import 'package:cuppa_mobile/common/constants.dart';
import 'package:cuppa_mobile/common/globals.dart';
import 'package:cuppa_mobile/common/icons.dart';
import 'package:cuppa_mobile/common/toast.dart';
import 'package:cuppa_mobile/data/localization.dart';

import 'dart:async' show Completer;
import 'dart:io' show Platform;

import 'package:collection/collection.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

final FlutterLocalNotificationsPlugin notify = .new();

// Initialize notifications plugin
Future<void> initializeNotifications() async {
  await notify.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings(notifyIcon),
      iOS: DarwinInitializationSettings(
        // Wait to request permissions when user starts a timer
        requestSoundPermission: false,
        requestBadgePermission: false,
        requestAlertPermission: false,
      ),
    ),
  );

  if (Platform.isAndroid) {
    try {
      hasNotifyChannelSettings =
          await _notifyChannel.invokeMethod<bool>('hasChannelSettings') ??
          false;
    } catch (e) {
      debugPrint('Notification channel settings error: $e');
    }
  }

  hasAlarmKit = await alarmService.checkAvailable();
}

// Notification pattern
const List<int> notifyVibrateDelay = [0];
const List<int> notifyVibrateSubpattern = [400, 200, 400];
const List<int> notifyVibratePause = [1000];
final Int64List notifyVibratePattern = .fromList(
  notifyVibrateDelay +
      notifyVibrateSubpattern +
      notifyVibratePause +
      notifyVibrateSubpattern +
      notifyVibratePause +
      notifyVibrateSubpattern,
);

// Request notification permissions
Completer<void>? _permissionsCompleter;
Future<void> requestNotifyPermissions() async {
  if (_permissionsCompleter != null) {
    return _permissionsCompleter!.future;
  }
  _permissionsCompleter = Completer<void>();
  try {
    if (Platform.isIOS) {
      await notify
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } else {
      await notify
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
    _permissionsCompleter!.complete();
  } catch (e) {
    _permissionsCompleter!.completeError(e);
    rethrow;
  } finally {
    _permissionsCompleter = null;
  }
}

// Alert changes run one at a time on iOS so a stale one can't land last
Future<void> _alertQueue = Future.value();
Future<T> _enqueueAlert<T>(Future<T> Function() change) {
  if (!Platform.isIOS) {
    return change();
  }
  final Future<T> result = _alertQueue.then((_) => change());
  _alertQueue = result.then((_) {}, onError: (_) {});
  return result;
}

// Determine Android notification channel, with silent overriding alarm
@visibleForTesting
String notifyChannelID({required bool silent, required bool alarm}) {
  if (silent) {
    return notifyChannelSilent;
  }
  return alarm ? notifyChannelAlarm : notifyChannel;
}

// Create the alarm channel before its first alert (Android only)
Future<void> createAlarmChannel() async {
  if (skipNotify || !Platform.isAndroid) {
    return;
  }

  try {
    await requestNotifyPermissions();
    // Must match the channel configured in sendNotification
    await notify
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          AndroidNotificationChannel(
            notifyChannelAlarm,
            AppString.notification_channel_alarm.translate(),
            importance: .high,
            showBadge: true,
            enableLights: true,
            enableVibration: true,
            vibrationPattern: notifyVibratePattern,
            playSound: true,
            sound: const UriAndroidNotificationSound(notifyAlarmSoundUri),
            audioAttributesUsage: .alarm,
          ),
        );
  } catch (e) {
    debugPrint('Alarm channel error: $e');
  }
}

// Open OS settings to change the alarm channel sound (Android only)
Future<void> openAlarmChannelSettings() async {
  if (skipNotify || !Platform.isAndroid) {
    return;
  }

  await createAlarmChannel();
  try {
    await _notifyChannel.invokeMethod<void>('openChannelSettings', {
      'channelId': notifyChannelAlarm,
    });
  } catch (e) {
    debugPrint('Alarm channel settings error: $e');
    await openNotificationSettings();
  }
}

// Request permission to use system alarms (iOS only)
Future<void> requestAlarmPermission() async {
  if (skipNotify || !hasAlarmKit) {
    return;
  }

  await _enqueueAlert(alarmService.requestPermission);
}

// Send or update a brewing complete notification, or system alarm on iOS
Future<void> sendNotification(
  int notifyID,
  String teaName,
  int secs, {
  bool silent = false,
  bool preNotify = false,
  bool alarm = false,
}) async {
  if (skipNotify) {
    return;
  }

  // Ringing needs Android 8+, but an imported setting can enable it anywhere
  final String channelID = notifyChannelID(
    silent: silent,
    alarm: alarm && hasNotifyChannelSettings,
  );

  // Configure notification
  String title;
  String text;
  if (preNotify && secs > preNotifySeconds) {
    secs -= preNotifySeconds;
    title = AppString.notification_pre_title.translate();
    text = AppString.notification_pre_text.translate(teaName: teaName);
  } else {
    title = AppString.notification_title.translate();
    text = AppString.notification_text.translate(teaName: teaName);
  }
  final tz.TZDateTime notifyTime = tz.TZDateTime.now(tz.local)
      .add(Duration(seconds: secs));

  await _enqueueAlert(() async {
    if (hasAlarmKit) {
      if (alarm &&
          !silent &&
          await alarmService.schedule(notifyID, text, notifyTime)) {
        await notify.cancel(id: notifyID);
        return;
      }
      // Fall back to a notification
      await alarmService.cancel(notifyID);
    }
    await _scheduleNotification(notifyID, title, text, notifyTime, channelID);
  });
}

// Schedule a brewing complete notification
Future<void> _scheduleNotification(
  int notifyID,
  String title,
  String text,
  tz.TZDateTime notifyTime,
  String channelID,
) async {
  final bool silent = channelID == notifyChannelSilent;
  final bool ring = channelID == notifyChannelAlarm;

  await requestNotifyPermissions();

  if (Platform.isAndroid && ring) {
    // Stop any previous alert that is still ringing
    await notify.cancel(id: notifyID);
  } else if (Platform.isAndroid) {
    // Cancel existing notification if channel needs to be changed
    List<PendingNotificationRequest> pendingNotifications = await notify
        .pendingNotificationRequests();
    for (final notification in pendingNotifications) {
      if (notification.payload != null &&
          notification.id == notifyID &&
          notification.payload != channelID) {
        await notify.cancel(id: notifyID);
      }
    }
  }

  // Configure and schedule the alarm
  NotificationDetails notifyDetails = .new(
    android: AndroidNotificationDetails(
      channelID,
      switch (channelID) {
        notifyChannelSilent =>
          AppString.notification_channel_silent.translate(),
        notifyChannelAlarm => AppString.notification_channel_alarm.translate(),
        _ => AppString.notification_channel_name.translate(),
      },
      importance: .high,
      priority: .high,
      visibility: .public,
      channelShowBadge: true,
      showWhen: true,
      enableLights: true,
      color: notifyColor,
      enableVibration: true,
      vibrationPattern: notifyVibratePattern,
      playSound: !silent,
      sound: silent
          ? null
          : ring
          ? const UriAndroidNotificationSound(notifyAlarmSoundUri)
          : const RawResourceAndroidNotificationSound(notifySound),
      audioAttributesUsage: .alarm,
      // Android 16+ plays alarm audio as notification audio unless the category is alarm
      category: silent ? null : .alarm,
      // Ring until dismissed or timed out
      additionalFlags: ring ? .fromList([notifyFlagInsistent]) : null,
      timeoutAfter: ring ? notifyAlarmTimeoutMs : null,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: !silent,
      presentBanner: true,
      presentList: true,
      sound: silent ? null : notifySoundIOS,
      interruptionLevel: .timeSensitive,
    ),
  );
  await notify.zonedSchedule(
    id: notifyID,
    title: title,
    body: text,
    scheduledDate: notifyTime,
    notificationDetails: notifyDetails,
    payload: channelID,
    androidScheduleMode: .exactAllowWhileIdle,
  );
}

// Cancel a timer's notification or alarm
Future<void> cancelNotification(int notifyID) => _enqueueAlert(() async {
  await notify.cancel(id: notifyID);
  if (hasAlarmKit) {
    await alarmService.cancel(notifyID);
  }
});

// Cancel alarms left over from timers that are no longer active (iOS only)
Future<void> cancelInactiveAlarms(List<int> activeIDs) async {
  if (hasAlarmKit) {
    await _enqueueAlert(() => alarmService.cancelInactive(activeIDs));
  }
}

// Show or update an ongoing countdown notification (Android only)
Future<void> sendOngoingNotification(
  int notifyID,
  String teaName,
  int timerEndTime,
) async {
  if (skipNotify || !Platform.isAndroid) {
    return;
  }

  int ongoingID = notifyID == notifyID1 ? notifyOngoingID1 : notifyOngoingID2;

  // Auto-dismiss the notification when the timer completes
  int timeoutMs = timerEndTime - DateTime.now().millisecondsSinceEpoch;
  if (timeoutMs <= 0) {
    return;
  }

  await requestNotifyPermissions();

  NotificationDetails notifyDetails = .new(
    android: AndroidNotificationDetails(
      notifyOngoingChannel,
      AppString.notification_channel_ongoing.translate(),
      importance: .low,
      priority: .low,
      ongoing: true,
      autoCancel: false,
      showWhen: true,
      usesChronometer: true,
      chronometerCountDown: true,
      when: timerEndTime,
      timeoutAfter: timeoutMs,
      playSound: false,
      enableVibration: false,
      icon: notifyIcon,
      color: notifyColor,
    ),
  );

  await notify.show(
    id: ongoingID,
    title: teaName,
    body: null,
    notificationDetails: notifyDetails,
  );
}

// Cancel an ongoing countdown notification (Android only)
Future<void> cancelOngoingNotification(int notifyID) async {
  if (skipNotify || !Platform.isAndroid) {
    return;
  }

  int ongoingID = notifyID == notifyID1 ? notifyOngoingID1 : notifyOngoingID2;
  await notify.cancel(id: ongoingID);
}

// Open OS notification settings for the app
Future<bool?> openNotificationSettings() =>
    notify.openAppNotificationSettings();

// Native method channels for notification settings
const _audioChannel = MethodChannel('cuppa_audio');
const _notifyChannel = MethodChannel('cuppa_notifications');

// Device settings that can keep timer alerts from being heard
enum NotifyIssue {
  disabled,
  muted,
  timeSensitive,
  alarmsDisabled;

  // Localized description of the issue
  String get message => switch (this) {
    .disabled => AppString.notify_issue_disabled.translate(),
    .muted => AppString.notify_issue_muted.translate(),
    .timeSensitive => AppString.notify_issue_time_sensitive.translate(),
    .alarmsDisabled => AppString.notify_issue_alarms_disabled.translate(),
  };
}

// Check for the most severe notification issue, if any, ignoring sound issues
// if timers default to silent
Future<NotifyIssue?> checkNotifyIssue({
  bool silent = false,
  bool alarm = false,
}) async {
  if (skipNotify) {
    return null;
  }

  try {
    return Platform.isIOS
        ? await checkNotifyIssueIOS(silent: silent, alarm: alarm)
        : await _checkNotifyIssueAndroid(silent: silent, alarm: alarm);
  } catch (e) {
    debugPrint('Notification check error: $e');
    return null;
  }
}

@visibleForTesting
Future<NotifyIssue?> checkNotifyIssueIOS({
  bool silent = false,
  bool alarm = false,
}) async {
  // Alarms aren't affected by notification settings
  if (hasAlarmKit && alarm && !silent) {
    return await _enqueueAlert(alarmService.isDenied) ? .alarmsDisabled : null;
  }

  final Map<String, dynamic>? settings = await _notifyChannel
      .invokeMapMethod<String, dynamic>('getNotificationSettings');
  if (settings == null) {
    return null;
  }

  // Permission is requested when the first timer starts
  if (settings['status'] == 'denied') {
    return .disabled;
  }
  if (settings['status'] == 'notDetermined') {
    return null;
  }
  if (!silent && settings['soundEnabled'] == false) {
    return .muted;
  }
  if (settings['timeSensitiveEnabled'] == false) {
    return .timeSensitive;
  }
  return null;
}

Future<NotifyIssue?> _checkNotifyIssueAndroid({
  bool silent = false,
  bool alarm = false,
}) async {
  final AndroidFlutterLocalNotificationsPlugin? android = notify
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  final List<AndroidNotificationChannel>? channels = await android
      ?.getNotificationChannels();
  return notifyIssueAndroid(
    enabled: await android?.areNotificationsEnabled(),
    channels: channels ?? [],
    silent: silent,
    alarm: alarm,
  );
}

@visibleForTesting
NotifyIssue? notifyIssueAndroid({
  required bool? enabled,
  required List<AndroidNotificationChannel> channels,
  bool silent = false,
  bool alarm = false,
}) {
  // Channels are only created once a timer has run, after requesting permission
  if (channels.isEmpty) {
    return null;
  }
  if (enabled == false) {
    return .disabled;
  }
  if (silent) {
    return null;
  }

  final AndroidNotificationChannel? channel = channels.firstWhereOrNull(
    (channel) => channel.id == notifyChannelID(silent: silent, alarm: alarm),
  );
  if (channel != null &&
      (!channel.playSound ||
          channel.importance.value < Importance.defaultImportance.value)) {
    return .muted;
  }
  return null;
}

// Whether alarm volume is at its minimum (Android only)
Future<bool> isAlarmVolumeLow() async {
  if (skipNotify || !Platform.isAndroid) {
    return false;
  }

  try {
    final Map<String, int>? volume = await _audioChannel
        .invokeMapMethod<String, int>('getAlarmVolume');
    return volume != null && volume['current']! <= volume['min']!;
  } catch (e) {
    debugPrint('Alarm volume error: $e');
    return false;
  }
}

// Show the system alarm volume slider (Android only)
Future<void> showAlarmVolume() async {
  if (!Platform.isAndroid) {
    return;
  }

  await _audioChannel.invokeMethod<void>('showAlarmVolume');
}

// Warn if a timer alert would be inaudible, then not again until the user
// adjusts the volume or it's found above minimum
bool _alarmVolumeWarned = false;
Future<void> warnIfAlarmVolumeLow() async {
  if (!await isAlarmVolumeLow()) {
    _alarmVolumeWarned = false;
    return;
  }
  if (_alarmVolumeWarned) {
    return;
  }

  final OverlayState? overlay = navigatorKey.currentState?.overlay;
  if (overlay == null || !overlay.mounted) {
    return;
  }

  _alarmVolumeWarned = true;
  Toast.show(
    overlay.context,
    overlay: overlay,
    message: AppString.notify_issue_alarm_volume.translate(),
    actionLabel: AppString.adjust_button.translate(),
    actionIcon: launchIcon.icon,
    onActionPressed: () {
      _alarmVolumeWarned = false;
      showAlarmVolume();
    },
    position: .top,
    duration: const .new(seconds: 6),
  );
}
