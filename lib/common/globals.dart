/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    globals.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa globals

import 'package:cuppa_mobile/common/alarm_service.dart';
import 'package:cuppa_mobile/common/constants.dart';
import 'package:cuppa_mobile/common/live_activity_service.dart';

import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:region_settings/region_settings.dart';

// Test mode
bool skipNotify = false;
bool skipTutorial = false;

// Whether the OS has per-channel notification settings (Android 8+)
bool hasNotifyChannelSettings = false;

// Whether the OS supports alarms from apps (iOS 26.1+)
bool hasAlarmKit = false;

// Global navigator
final navigatorKey = GlobalKey<NavigatorState>();

// Device info
late RegionSettings regionSettings;

// Package info
PackageInfo packageInfo = PackageInfo(
  appName: unknownString,
  packageName: unknownString,
  version: unknownString,
  buildNumber: unknownString,
);

// Live Activity service
final liveActivityService = LiveActivityService();

// System alarm service
final alarmService = AlarmService();

// App store review prompt
Function checkReviewPrompt = () {};
