/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    tutorial.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa tutorial

import 'package:cuppa_mobile/common/constants.dart';
import 'package:cuppa_mobile/common/globals.dart';
import 'package:cuppa_mobile/common/icons.dart';
import 'package:cuppa_mobile/common/text_styles.dart';
import 'package:cuppa_mobile/data/localization.dart';
import 'package:cuppa_mobile/data/prefs.dart';
import 'package:cuppa_mobile/data/provider.dart';
import 'package:cuppa_mobile/data/tea_timer.dart';

import 'package:material_ui/material_ui.dart';
import 'package:showcaseview/showcaseview.dart';

// Tutorial widget keys
final GlobalKey tutorialKey1 = GlobalKey();
final GlobalKey tutorialKey2 = GlobalKey();
final GlobalKey tutorialKey3 = GlobalKey();
final GlobalKey tutorialKey4 = GlobalKey();
final GlobalKey tutorialKey5 = GlobalKey();
final GlobalKey tutorialKey6 = GlobalKey();
Map<GlobalKey, List<AppString>> tutorialSteps = {
  tutorialKey1: [.tutorial_text1],
  tutorialKey2: [.tutorial_text2, .prefs_title],
  tutorialKey3: [.tutorial_text3, .teas_title],
  tutorialKey4: [.tutorial_text4],
  tutorialKey6: [.tutorial_text6],
  tutorialKey5: [.tutorial_text5],
};

// New feature tips, shown on their own
final GlobalKey alarmTipKey = GlobalKey();
Map<GlobalKey, List<AppString>> featureTips = {
  alarmTipKey: [.tip_alarm_notify],
};

// Start the tutorial
void startTutorial() {
  if (!skipTutorial) {
    ShowcaseView.get().startShowCase(
      tutorialSteps.keys.toList(),
      delay: Duration(milliseconds: 400),
    );
  }
}

// Tell existing users about ringing like an alarm, once and only while idle
Future<void> showAlarmTip(AppProvider provider) async {
  if (skipTutorial ||
      !(hasAlarmKit || hasNotifyChannelSettings) ||
      !Prefs.showAlarmTip) {
    return;
  }
  if (provider.alarmNotify) {
    Prefs.setSkipAlarmTip();
    return;
  }

  // Allow time for a shortcut to start a timer or the user to navigate away
  await Future<void>.delayed(alarmTipDelay);
  final ShowcaseView showcase = ShowcaseView.get();
  if (activeTimerCount > 0 ||
      (navigatorKey.currentState?.canPop() ?? false) ||
      showcase.isShowcaseRunning ||
      !showcase.isTargetRendered(alarmTipKey)) {
    return;
  }
  showcase.startShowCase([alarmTipKey]);
  Prefs.setSkipAlarmTip();
}

// Define a tutorial tooltip
Widget tutorialTooltip({
  required BuildContext context,
  required GlobalKey key,
  bool showArrow = true,
  bool showBorder = false,
  required Widget child,
}) {
  final List<AppString>? text = tutorialSteps[key] ?? featureTips[key];
  if (text != null) {
    Color backgroundColor = Theme.of(context).colorScheme.primaryContainer;
    Color foregroundColor = Theme.of(context).colorScheme.onPrimaryContainer;
    Color highlightColor = Theme.of(context).colorScheme.error;
    return Showcase(
      key: key,
      title: text.length == 2 ? text[1].translate() : null,
      titleTextStyle: textStyleTutorialTitle.copyWith(color: foregroundColor),
      titleAlignment: .centerLeft,
      description: text[0].translate(),
      descTextStyle: textStyleTutorial.copyWith(color: foregroundColor),
      descriptionAlignment: .centerLeft,
      tooltipPadding: const .all(12),
      tooltipBackgroundColor: backgroundColor,
      showArrow: showArrow,
      overlayOpacity: 0,
      blurValue: showArrow && !showBorder ? 2.5 : 0.0,
      targetShapeBorder: RoundedRectangleBorder(
        side: BorderSide(
          color: showBorder ? highlightColor : Colors.transparent,
          width: 4,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
      ),
      tooltipActionConfig: const TooltipActionConfig(
        alignment: .end,
        position: .inside,
        gapBetweenContentAndAction: 0,
      ),
      tooltipActions: [
        TooltipActionButton(
          type: .next,
          name: '',
          tailIcon: ActionButtonIcon(
            icon: featureTips.containsKey(key) || key == tutorialSteps.keys.last
                ? doneIcon(color: foregroundColor)
                : forwardIcon(color: foregroundColor),
          ),
          backgroundColor: Colors.transparent,
          padding: .zero,
        ),
      ],
      disableMovingAnimation: true,
      disableScaleAnimation: false,
      scaleAnimationDuration: longAnimationDuration,
      scaleAnimationAlignment: .center,
      onToolTipClick: () => ShowcaseView.get().next(),
      child: child,
    );
  } else {
    return Container(child: child);
  }
}
