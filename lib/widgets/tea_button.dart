/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    tea_button.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa tea timer button

import 'package:cuppa_mobile/common/accessibility.dart';
import 'package:cuppa_mobile/common/colors.dart';
import 'package:cuppa_mobile/common/constants.dart';
import 'package:cuppa_mobile/common/helpers.dart';
import 'package:cuppa_mobile/common/icons.dart';
import 'package:cuppa_mobile/common/padding.dart';
import 'package:cuppa_mobile/common/text_styles.dart';
import 'package:cuppa_mobile/data/localization.dart';
import 'package:cuppa_mobile/data/prefs.dart';
import 'package:cuppa_mobile/data/provider.dart';
import 'package:cuppa_mobile/data/tea.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

// Widget defining a timer button
class TeaButton extends StatelessWidget {
  const TeaButton({
    super.key,
    required this.tea,
    required this.fade,
    required this.scale,
    required this.reserveCancelSpace,
    this.onPressed,
    this.onLongPress,
    this.onCancelPressed,
  });

  final Tea tea;
  final bool fade;
  final double scale;
  final bool reserveCancelSpace;
  final Function()? onPressed;
  final Function()? onLongPress;
  final Function()? onCancelPressed;

  void _handleTap() {
    if (onPressed != null) {
      HapticFeedback.lightImpact();
      onPressed!();
    }
  }

  void _handleLongPress() {
    if (onLongPress != null) {
      HapticFeedback.mediumImpact();
      onLongPress!();
    }
  }

  void _handleCancelTap() {
    if (onCancelPressed != null) {
      HapticFeedback.lightImpact();
      onCancelPressed!();
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProvider provider = Provider.of<AppProvider>(context, listen: false);
    Color textColor = tea.isActive ? timerActiveColor : tea.getColor();
    double extraInfoSize = textStyleButtonTertiary.fontSize! * scale;
    bool showCancel = onCancelPressed != null && tea.isActive;

    // Combined timer start and cancel buttons
    return Column(
      mainAxisSize: .min,
      children: [
        Card(
          margin: largeDefaultPadding,
          elevation: tea.isActive ? 0.0 : 1.0,
          clipBehavior: .antiAlias,
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: .min,
              children: [
                _timerButton(context, textColor, extraInfoSize, provider),
                _cancelButton(context, showCancel),
              ],
            ),
          ),
        ),
        // Holds the cancel button's space while it is hidden
        if (reserveCancelSpace) _cancelButtonSpacer(showCancel),
      ],
    );
  }

  // Start tea timer button
  DecoratedBox _timerButton(
    BuildContext context,
    Color textColor,
    double extraInfoSize,
    AppProvider provider,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(color: tea.isActive ? tea.getColor() : null),
      child: IgnorePointer(
        ignoring: onPressed == null && onLongPress == null,
        // One screen reader stop with the brewing details in words
        child: MergeSemantics(
          child: InkWell(
            onTap: _handleTap,
            onLongPress: _handleLongPress,
            child: Semantics(
              button: true,
              enabled: onPressed != null,
              selected: tea.isActive,
              label: _semanticsLabel(context, provider),
              onLongPressHint: AppString.settings_title.translate(),
              excludeSemantics: true,
              child: AnimatedOpacity(
                opacity: fade ? fadeOpacity : noOpacity,
                duration: longAnimationDuration,
                child: Container(
                  constraints: BoxConstraints(
                    minHeight: teaButtonHeight * scale,
                    minWidth: teaButtonWidth * scale,
                  ),
                  margin: largeDefaultPadding,
                  // Timer icon with tea name
                  child: Column(
                    mainAxisAlignment: .center,
                    children: [
                      Row(
                        mainAxisAlignment: .center,
                        children: [
                          Icon(
                            tea.teaIcon,
                            color: textColor,
                            size: teaIconSize * scale,
                          ),
                          // Infusion number indicator
                          if (tea.multipleInfusions)
                            _InfusionBadge(
                              tea: tea,
                              textColor: textColor,
                              scale: scale,
                            ),
                        ],
                      ),
                      Text(
                        tea.name,
                        style: textStyleButton.copyWith(
                          color: textColor,
                          fontSize: textStyleButton.fontSize! * scale,
                        ),
                      ),
                      // Optional extra info: brew time, temp, and ratio display
                      Column(
                        mainAxisAlignment: .center,
                        mainAxisSize: .min,
                        children: [
                          Row(
                            mainAxisAlignment: .center,
                            children: [
                              // Brew time
                              _extraInfoItem(
                                infoType: ExtraInfo.brewTime,
                                text: formatTimer(tea.currentBrewTime),
                                color: textColor,
                                fontSize: extraInfoSize,
                              ),
                              // Brew temperature
                              _extraInfoItem(
                                infoType: ExtraInfo.brewTemp,
                                text: tea.brewTemp > roomTemp
                                    ? tea.getTempDisplay(
                                        useCelsius: provider.useCelsius,
                                      )
                                    : '',
                                color: textColor,
                                fontSize: extraInfoSize,
                              ),
                            ],
                          ),
                          // Brew ratio
                          _extraInfoItem(
                            infoType: ExtraInfo.brewRatio,
                            text: tea.brewRatio.ratioString,
                            color: textColor,
                            fontSize: extraInfoSize,
                            isEnabled: provider.useBrewRatios,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Tea name with brew time, temperature, ratio, and infusion for screen readers
  String _semanticsLabel(BuildContext context, AppProvider provider) {
    return [
      tea.name,
      spokenTimer(context, tea.currentBrewTime),
      if (tea.brewTemp > roomTemp)
        tea.getTempDisplay(useCelsius: provider.useCelsius),
      if (provider.useBrewRatios) tea.brewRatio.ratioString,
      if (tea.multipleInfusions)
        AppString.tea_infusion_of.translate(
          currentInfusion: tea.currentInfusion,
          totalInfusions: tea.numInfusions,
        ),
    ].join(', ');
  }

  // Text widget for extra info item
  Widget _extraInfoItem({
    required ExtraInfo infoType,
    required String text,
    required Color color,
    required double fontSize,
    bool isEnabled = true,
  }) {
    return Selector<AppProvider, bool>(
      selector: (_, provider) =>
          isEnabled && provider.showExtraList.contains(infoType),
      builder: (context, isVisible, child) => Visibility(
        visible: isVisible,
        child: Container(
          padding: rowPadding,
          child: Text(
            text,
            style: textStyleButtonTertiary.copyWith(
              color: color,
              fontSize: fontSize,
            ),
          ),
        ),
      ),
    );
  }

  // Cancel tea timer button (slides out from below when timer is active)
  AnimatedSize _cancelButton(BuildContext context, bool showCancel) {
    return AnimatedSize(
      duration: longAnimationDuration,
      curve: Curves.easeInOut,
      child: showCancel
          ? MergeSemantics(
              child: InkWell(
                onTap: _handleCancelTap,
                child: Semantics(
                  button: true,
                  // Names the tea, since two timers can each show a Cancel
                  label: '${AppString.cancel_button.translate()}, ${tea.name}',
                  excludeSemantics: true,
                  child: Ink(
                    color: Theme.of(context).colorScheme.error,
                    child: SizedBox(
                      height: cancelButtonHeight * scale,
                      child: Row(
                        mainAxisAlignment: .center,
                        spacing: smallSpacing,
                        children: [
                          cancelIcon(
                            color: Theme.of(context).colorScheme.onError,
                          ),
                          Text(
                            AppString.cancel_button.translate(),
                            style: textStyleButtonTertiary.copyWith(
                              color: Theme.of(context).colorScheme.onError,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  // Empty space that yields to the cancel button as it slides out
  AnimatedSize _cancelButtonSpacer(bool showCancel) {
    return AnimatedSize(
      duration: longAnimationDuration,
      curve: Curves.easeInOut,
      child: SizedBox(
        width: 0,
        height: showCancel ? 0 : cancelButtonHeight * scale,
      ),
    );
  }
}

// Infusion counter badge
class _InfusionBadge extends StatelessWidget {
  const _InfusionBadge({
    required this.tea,
    required this.textColor,
    required this.scale,
  });

  final Tea tea;
  final Color textColor;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final infusion = context.select<AppProvider, int>(
      (p) => tea.currentInfusion,
    );
    return Row(
      children: [
        Icon(
          Icons.restart_alt,
          color: textColor,
          size: textStyleButton.fontSize! * scale,
        ),
        Text(
          '$infusion',
          style: textStyleButton.copyWith(
            color: textColor,
            fontSize: textStyleButton.fontSize! * scale,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
