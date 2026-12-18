/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    platform_adaptive.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa platform adaptive elements
// - Icons for Android and iOS
// - Buttons and controls for Android and iOS
// - Text form field for Android and iOS
// - PlatformAdaptiveDialog alert dialog for context platform
// - Create NavBar and BottomNavBar page navigation for context platform
// - openPlatformAdaptiveSelectList action sheet/dialog selector for context platform

import 'package:cuppa_mobile/common/colors.dart';
import 'package:cuppa_mobile/common/constants.dart';
import 'package:cuppa_mobile/common/icons.dart';
import 'package:cuppa_mobile/common/padding.dart';
import 'package:cuppa_mobile/common/text_styles.dart';

import 'dart:io' show Platform;
import 'dart:ui' show FlutterView;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

// Platform specific icons
Icon get platformSettingsIcon => Platform.isIOS
    ? const Icon(CupertinoIcons.settings_solid)
    : const Icon(Icons.settings);

Icon get platformAboutIcon => Platform.isIOS
    ? const Icon(CupertinoIcons.question)
    : const Icon(Icons.help);

Icon get platformStatsIcon => Platform.isIOS
    ? const Icon(CupertinoIcons.chart_pie)
    : const Icon(Icons.pie_chart_outline);

Icon get platformAddIcon =>
    Platform.isIOS ? const Icon(CupertinoIcons.add) : const Icon(Icons.add);

Icon get platformSortIcon => Platform.isIOS
    ? const Icon(CupertinoIcons.sort_down)
    : const Icon(Icons.swap_vert);

Icon get platformExportIcon => Platform.isIOS
    ? const Icon(CupertinoIcons.floppy_disk)
    : const Icon(Icons.save);

Icon get platformImportIcon => Platform.isIOS
    ? const Icon(CupertinoIcons.arrow_up_doc)
    : const Icon(Icons.upload_file);

Icon get platformChevronIcon => Platform.isIOS
    ? Icon(CupertinoIcons.chevron_right)
    : Icon(Icons.chevron_right);

Icon getPlatformEditIcon({double? size}) {
  return Platform.isIOS
      ? Icon(CupertinoIcons.pencil_ellipsis_rectangle, size: size)
      : Icon(Icons.edit, size: size);
}

Icon getPlatformRemoveIcon([Color? color]) {
  return Platform.isIOS
      ? Icon(CupertinoIcons.trash_fill, color: color)
      : Icon(Icons.delete_outline, color: color);
}

Icon getPlatformRemoveAllIcon([Color? color]) {
  return Platform.isIOS
      ? Icon(CupertinoIcons.square_stack_3d_up_slash_fill, color: color)
      : Icon(Icons.delete_sweep_outlined, color: color);
}

// Active color for checkboxes and other widgets
Color? getAdaptiveActiveColor(BuildContext context) {
  return Platform.isIOS
      ? CupertinoColors.systemBlue.resolveFrom(context)
      : null;
}

// Nav bar glass button dimensions, from the shell's metrics so the timer
// page's floating buttons line up with hoisted chrome
const double _navBarButtonSize = GlassNavPinnedMetrics.slot;
const double _navBarIconSize = GlassNavPinnedMetrics.iconSize;

// Shape and press-stretch of a hoisted chrome capsule, so floating buttons
// inflate on press exactly as the shell's own items do
const double _navBarButtonRadius = GlassNavPinnedMetrics.capsuleRadius;
const double _navBarButtonStretch = GlassNavPinnedMetrics.capsuleStretch;

// Edge inset of the pinned chrome, aligned with the page content
const double navBarChromeInset = pageInset;

// Top inset for nav buttons when there is no status bar to hold them off the
// screen edge, i.e. iPhone landscape. Read from the view as preferredSize has
// no context.
double get navBarTopInset {
  if (!Platform.isIOS) return 0;
  final FlutterView view =
      WidgetsBinding.instance.platformDispatcher.views.first;
  return view.padding.top / view.devicePixelRatio < pageInset ? pageInset : 0;
}

// Must match the shell's geometry or the chrome jumps while a dialog is up.
// Gap goes below the row: Scaffold insets the body by the bar's height.
const EdgeInsetsGeometry navBarPadding = .fromLTRB(
  navBarChromeInset,
  0,
  navBarChromeInset,
  smallSpacing,
);

// iPhone Duo's vertical strip, published by the iOS-only GlassNavigationShell
GlassVerticalBarData? verticalBarStrip(BuildContext context) =>
    GlassVerticalBar.maybeOf(context);

// Whether bars move into iPhone Duo's vertical strip beside the content
bool inVerticalBarStrip(BuildContext context) =>
    verticalBarStrip(context) != null;

// Whether the nav bar sits beside a top corner status bar, as on iPhone Duo
bool inStatusBarRow(BuildContext context) {
  final double top = MediaQuery.viewPaddingOf(context).top;
  if (!Platform.isIOS || top <= 0 || inVerticalBarStrip(context)) return false;
  final double width = MediaQuery.sizeOf(context).width;
  return MediaQuery.displayFeaturesOf(context).any((feature) {
    final Rect bounds = feature.bounds;
    return feature.type == .cutout &&
        bounds.top <= 0 &&
        (bounds.bottom - top).abs() <= 1 &&
        (bounds.left <= 1) != (bounds.right >= width - 1);
  });
}

// Takes no room below the status bar when the nav bar sits beside it
class _AdaptiveNavBarSlot extends StatelessWidget
    implements ObstructingPreferredSizeWidget {
  const _AdaptiveNavBarSlot({required this.bar, required this.besideStatusBar});

  final ObstructingPreferredSizeWidget bar;
  final bool besideStatusBar;

  @override
  Size get preferredSize => besideStatusBar ? .zero : bar.preferredSize;

  @override
  bool shouldFullyObstruct(BuildContext context) =>
      bar.shouldFullyObstruct(context);

  @override
  Widget build(BuildContext context) => bar;
}

ObstructingPreferredSizeWidget? _navBarSlot(
  ObstructingPreferredSizeWidget? appBar, {
  required bool besideStatusBar,
}) => appBar == null
    ? null
    : _AdaptiveNavBarSlot(bar: appBar, besideStatusBar: besideStatusBar);

// Beside the status bar the nav bar has no blur, so fade as GlassScaffold does;
// doubled because GlassScrollEdgeStyle.hard curves over half the height given
double _statusBarRowFadeHeight(BuildContext context) =>
    (MediaQuery.viewPaddingOf(context).top + 20) * 2;

// Platform adaptive page scaffold
Widget adaptiveScaffold({
  required Widget body,
  ObstructingPreferredSizeWidget? appBar,
  PlatformAdaptiveBottomNavBar? bottomNavigationBar,
  Color? backgroundColor,
  bool resizeToAvoidBottomInset = true,
}) {
  if (Platform.isIOS) {
    if (bottomNavigationBar != null) {
      // With bottom nav bar: Material Scaffold so GlassBottomBar integrates
      // correctly. AnnotatedRegion provides status bar style since Material
      // Scaffold doesn't manage it automatically without a Material AppBar.
      return Builder(
        builder: (context) {
          final ThemeData theme = Theme.of(context);
          final bool isDark = theme.brightness == Brightness.dark;
          final Color bgColor =
              backgroundColor ?? theme.scaffoldBackgroundColor;
          final bool tabBarInStrip = inVerticalBarStrip(context);
          final bool besideStatusBar = inStatusBarRow(context);
          // Built the same either side of a posture change so the page body
          // is never remounted. The strip tab bar sits outside the Scaffold
          // so the keyboard covers it rather than pushing it up.
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Stack(
              fit: .expand,
              children: [
                Scaffold(
                  appBar: _navBarSlot(appBar, besideStatusBar: besideStatusBar),
                  backgroundColor: backgroundColor,
                  resizeToAvoidBottomInset: resizeToAvoidBottomInset,
                  extendBodyBehindAppBar: true,
                  extendBody: true,
                  body: Material(
                    type: .transparency,
                    child: GlassScrollEdgeEffect(
                      fadeTop: appBar != null && besideStatusBar,
                      fadeBottom: false,
                      topFadeHeight: _statusBarRowFadeHeight(context),
                      style: .hard,
                      fadeColor: bgColor,
                      child: body,
                    ),
                  ),
                  bottomNavigationBar: tabBarInStrip
                      ? null
                      : bottomNavigationBar,
                ),
                // Fills the screen to align itself into the strip; its empty
                // area passes taps through to the page
                if (tabBarInStrip)
                  Positioned.fill(
                    key: const ValueKey('strip_tab_bar'),
                    child: Material(
                      type: .transparency,
                      child: bottomNavigationBar,
                    ),
                  ),
              ],
            ),
          );
        },
      );
    } else {
      // Without bottom nav: CupertinoPageScaffold for correct layout.
      // AnnotatedRegion provides a baseline status bar style for pages that
      // have no SliverAppBar (e.g. the timer page). Pages with adaptivePageHeader
      // also set systemOverlayStyle directly on their SliverAppBar so the
      // correct style is applied even as it scrolls through the status bar area.
      return Builder(
        builder: (context) {
          final ThemeData theme = Theme.of(context);
          final bool isDark = theme.brightness == Brightness.dark;
          final Color bgColor =
              backgroundColor ?? theme.scaffoldBackgroundColor;
          final bool besideStatusBar = inStatusBarRow(context);
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: CupertinoPageScaffold(
              navigationBar: _navBarSlot(
                appBar,
                besideStatusBar: besideStatusBar,
              ),
              backgroundColor: bgColor,
              resizeToAvoidBottomInset: resizeToAvoidBottomInset,
              child: Material(
                type: .transparency,
                child: GlassScrollEdgeEffect(
                  fadeTop: appBar != null && besideStatusBar,
                  fadeBottom: false,
                  topFadeHeight: _statusBarRowFadeHeight(context),
                  style: .hard,
                  fadeColor: bgColor,
                  child: body,
                ),
              ),
            ),
          );
        },
      );
    }
  } else {
    return Scaffold(
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    );
  }
}

// Nav bar action button with styling appropriate to platform
Widget adaptiveNavBarActionButton(
  BuildContext context, {
  required Widget icon,
  required Function()? onPressed,
  required String semanticLabel,
}) {
  if (Platform.isIOS) {
    final Color primaryColor = CupertinoTheme.of(context).primaryColor;
    // Sized as a lone control in iPhone Duo's strip, to match hoisted chrome
    final bool inStrip = inVerticalBarStrip(context);
    final double size = inStrip
        ? GlassVerticalBarMetrics.controlExtent
        : _navBarButtonSize;
    return GlassButton.custom(
      onTap: onPressed ?? () {},
      enabled: onPressed != null,
      label: semanticLabel,
      width: size,
      height: size,
      shape: LiquidRoundedRectangle(
        borderRadius: inStrip ? size / 2 : _navBarButtonRadius,
      ),
      stretch: _navBarButtonStretch,
      useOwnLayer: true,
      // Shell chrome renders premium; unset, a lone button falls to standard
      quality: .premium,
      settings: _liquidGlassSettingsOf(context),
      child: IconTheme(
        data: IconThemeData(color: primaryColor, size: _navBarIconSize),
        child: icon,
      ),
    );
  } else {
    return IconButton(
      icon: icon,
      color: Theme.of(context).appBarTheme.actionsIconTheme?.color,
      onPressed: onPressed,
      tooltip: semanticLabel,
    );
  }
}

// Select list action appropriate to platform
Widget adaptiveSelectListAction({
  required Widget action,
  required Function() onTap,
}) {
  if (Platform.isIOS) {
    return _SelectListActionCapsule(onTap: onTap, child: action);
  } else {
    return GestureDetector(onTap: onTap, child: action);
  }
}

// An option in an iOS 26 action sheet, which is a capsule of the same fill and
// minimum height as a plain action, grown to fit whatever the option draws
class _SelectListActionCapsule extends StatelessWidget {
  const _SelectListActionCapsule({required this.child, required this.onTap});

  final Widget child;
  final Function() onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: dialogActionPadding,
      minimumSize: const Size(0, dialogActionHeight),
      borderRadius: .circular(dialogActionHeight / 2),
      color: _dialogActionColor.resolveFrom(context),
      onPressed: onTap,
      child: Material(type: .transparency, child: child),
    );
  }
}

// Alert dialog appropriate to platform; on iOS, the native alert platter
class PlatformAdaptiveDialog extends StatelessWidget {
  const PlatformAdaptiveDialog({
    super.key,
    this.title,
    this.message,
    this.content,
    required this.actions,
    this.scrollable = false,
    this.insetPadding,
  });

  final String? title;
  // Alert body text, styled like an iOS alert message
  final Widget? message;
  // Arbitrary widgets, which keep their own styling
  final Widget? content;
  final List<AdaptiveDialogAction> actions;
  // Android only: the iOS platter scrolls and avoids the keyboard by itself
  final bool scrollable;
  final EdgeInsets? insetPadding;

  @override
  Widget build(BuildContext context) {
    if (!Platform.isIOS) {
      return AlertDialog(
        title: title != null ? Text(title!) : null,
        content: message ?? content,
        actions: actions,
        scrollable: scrollable,
        insetPadding: insetPadding ?? dialogInsetPadding,
      );
    }

    return GlassDialog(
      settings: _overlayPlatterSettings(context),
      // Minimal quality is the only path that keeps an opaque tint fully opaque
      quality: _reduceTransparency(context) ? .minimal : null,
      title: title,
      content: message ?? content,
      actions: [
        for (final action in actions)
          GlassDialogAction(
            label: action.text,
            onPressed: action.onPressed,
            isPrimary: action.isDefaultAction,
            isDestructive: action.isDestructiveAction,
          ),
      ],
    );
  }
}

// Dialog action button appropriate to platform
class AdaptiveDialogAction extends StatelessWidget {
  const AdaptiveDialogAction({
    super.key,
    this.isDefaultAction = false,
    this.isDestructiveAction = false,
    required this.text,
    required this.onPressed,
  });

  final bool isDefaultAction;
  final bool isDestructiveAction;
  final String text;
  final Function()? onPressed;

  @override
  Widget build(BuildContext context) {
    if (!Platform.isIOS) {
      return isDestructiveAction
          ? TextButton(onPressed: onPressed, child: Text(text))
          : FilledButton.tonal(onPressed: onPressed, child: Text(text));
    }

    // Neutral fill like the alert platter's actions; default is semibold
    final Color neutralColor = _dialogActionColor.resolveFrom(context);
    final Color foregroundColor = onPressed == null
        ? CupertinoColors.tertiaryLabel.resolveFrom(context)
        : isDestructiveAction
        ? CupertinoColors.systemRed.resolveFrom(context)
        : CupertinoColors.label.resolveFrom(context);

    return CupertinoButton(
      padding: dialogActionPadding,
      minimumSize: const Size(0, dialogActionHeight),
      borderRadius: .circular(dialogActionHeight / 2),
      color: neutralColor,
      disabledColor: neutralColor,
      onPressed: onPressed,
      child: Text(
        text,
        style: textStyleDialogAction.copyWith(
          fontWeight: isDefaultAction ? FontWeight.w600 : null,
          color: foregroundColor,
        ),
        // Long labels wrap and grow the button, as iOS does, rather than
        // truncating at large text sizes
        textAlign: .center,
      ),
    );
  }
}

// Alert platter card for action sheets whose options GlassDialog can't draw
class _CupertinoAlertCard extends StatelessWidget {
  const _CupertinoAlertCard({this.header, this.body});

  final Widget? header;
  final Widget? body;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: .symmetric(vertical: dialogInsetPadding.vertical / 2),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: dialogWidth),
            child: Semantics(
              role: .dialog,
              namesRoute: true,
              scopesRoute: true,
              explicitChildNodes: true,
              label: MaterialLocalizations.of(context).alertDialogLabel,
              child: DefaultTextStyle(
                style: CupertinoTheme.of(context).textTheme.textStyle,
                child: GlassContainer.card(
                  useOwnLayer: true,
                  settings: _overlayPlatterSettings(context),
                  // Minimal keeps the opaque Reduce Transparency tint opaque
                  quality: _reduceTransparency(context) ? .minimal : .premium,
                  shape: const LiquidRoundedSuperellipse(
                    borderRadius: dialogRadius,
                  ),
                  padding: noPadding,
                  child: Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .stretch,
                    children: [
                      ?header,
                      if (body != null) Flexible(child: body!),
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
}

// Theme glass, fully frosted and densely tinted unless Reduce Transparency
LiquidGlassSettings? _overlayPlatterSettings(BuildContext context) =>
    GlassThemeData.of(context)
        .settingsFor(context)
        ?.applyTo(const LiquidGlassSettings())
        .copyWith(
          frost: _glassFrost,
          frostOpacity: 1,
          glassColor: _reduceTransparency(context)
              ? null
              : (GlassTheme.brightnessOf(context) == .dark
                        ? kGlassSolidSurfaceDarkElevated
                        : kGlassSolidSurfaceLight)
                    .withValues(alpha: _overlayPlatterTintAlpha),
        );

const double _overlayPlatterTintAlpha = 0.8;

// Selector list rendered as an iOS 26 action sheet
class _CupertinoSelectList extends StatelessWidget {
  const _CupertinoSelectList({
    required this.titleText,
    required this.buttonTextCancel,
    required this.itemCount,
    required this.itemBuilder,
  });

  final String titleText;
  final String buttonTextCancel;
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return _CupertinoAlertCard(
      header: Padding(
        padding: dialogTitlePadding,
        child: Text(
          titleText,
          textAlign: .center,
          style: textStyleDialogAction.copyWith(
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
      ),
      // The options and the cancel action form one scrolling stack, so a list
      // too long for the card scrolls instead of overflowing
      body: ListView.separated(
        padding: dialogActionsPadding,
        shrinkWrap: true,
        itemCount: itemCount + 1,
        itemBuilder: (context, index) => index < itemCount
            ? itemBuilder(context, index)
            : AdaptiveDialogAction(
                text: buttonTextCancel,
                onPressed: () => Navigator.of(context).pop(false),
              ),
        separatorBuilder: (context, index) =>
            const SizedBox(height: smallSpacing),
      ),
    );
  }
}

// Translucent neutral fill behind an action or a sheet option
const CupertinoDynamicColor _dialogActionColor =
    CupertinoDynamicColor.withBrightness(
      color: Color(0x1f000000),
      darkColor: Color(0x1cffffff),
    );

// Small button with styling appropriate to platform
Widget adaptiveSmallButton({
  required IconData icon,
  required Function()? onPressed,
}) {
  if (Platform.isIOS) {
    return CupertinoButton(
      padding: noPadding,
      onPressed: onPressed,
      child: Icon(icon),
    );
  } else {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(visualDensity: .compact),
      onPressed: onPressed,
      child: Icon(icon),
    );
  }
}

// Large button with styling appropriate to platform
Widget adaptiveLargeButton({
  required IconData icon,
  Color? iconColor,
  required Function()? onPressed,
}) {
  if (Platform.isIOS) {
    return CupertinoButton(
      minimumSize: Size(72, 72),
      padding: noPadding,
      onPressed: onPressed,
      child: Icon(icon, size: 36, color: iconColor),
    );
  } else {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        visualDensity: .comfortable,
        shape: RoundedRectangleBorder(borderRadius: .circular(12)),
        minimumSize: const Size(60, 60),
        padding: smallDefaultPadding,
      ),
      onPressed: onPressed,
      child: Icon(icon, size: 36, color: iconColor),
    );
  }
}

// Full width list action button with styling appropriate to platform: an iOS 26
// dialog action capsule, or a Material tonal button. Omitting the label gives a
// square icon-only button of the same height
Widget adaptiveListActionButton(
  BuildContext context, {
  required Widget icon,
  String? label,
  bool isDestructiveAction = false,
  required Function()? onPressed,
}) {
  if (Platform.isIOS) {
    final Color accentColor = isDestructiveAction
        ? CupertinoColors.systemRed.resolveFrom(context)
        : CupertinoTheme.of(context).primaryColor;
    final Color foregroundColor = onPressed != null
        ? accentColor
        : CupertinoColors.placeholderText.resolveFrom(context);
    final Color neutralColor = _dialogActionColor.resolveFrom(context);

    return CupertinoButton(
      padding: dialogActionPadding,
      minimumSize: const Size(dialogActionHeight, dialogActionHeight),
      borderRadius: .circular(dialogActionHeight / 2),
      color: neutralColor,
      disabledColor: neutralColor,
      onPressed: onPressed,
      child: Row(
        mainAxisSize: .min,
        spacing: xsmallSpacing,
        children: [
          IconTheme.merge(
            data: IconThemeData(color: foregroundColor),
            child: icon,
          ),
          if (label != null)
            Flexible(
              child: Text(
                label,
                style: textStyleDialogAction.copyWith(color: foregroundColor),
                textAlign: .center,
              ),
            ),
        ],
      ),
    );
  } else {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final ButtonStyle style = FilledButton.styleFrom(
      backgroundColor: colors.secondaryContainer,
      foregroundColor: isDestructiveAction
          ? colors.error
          : colors.onSecondaryContainer,
      minimumSize: const Size(dialogActionHeight, dialogActionHeight),
      padding: dialogActionPadding,
      shape: const StadiumBorder(),
    );

    return label != null
        ? FilledButton.icon(
            style: style,
            icon: icon,
            label: Text(label, style: textStyleButtonSecondary),
            onPressed: onPressed,
          )
        : FilledButton(style: style, onPressed: onPressed, child: icon);
  }
}

// Build a platform adaptive text form field with clear button and validation
Widget adaptiveTextFormField({
  required Color textColor,
  required Color? cursorColor,
  required TextEditingController controller,
  required String? Function(String?)? validator,
  required Function()? onCleared,
  required Function(String)? onChanged,
}) {
  if (Platform.isIOS) {
    return CupertinoFormSection.insetGrouped(
      margin: noPadding,
      backgroundColor: Colors.transparent,
      children: [
        Row(
          children: [
            Expanded(
              child: CupertinoTextFormFieldRow(
                controller: controller,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: true,
                enableInteractiveSelection: true,
                textCapitalization: .words,
                maxLines: 1,
                textAlignVertical: .center,
                padding: largeDefaultPadding,
                style: TextStyle(color: textColor),
                cursorColor: cursorColor,
                validator: validator,
                onChanged: onChanged,
              ),
            ),
            Visibility(
              visible: controller.text.isNotEmpty,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              // Clear field button
              child: CupertinoButton(
                padding: largeDefaultPadding,
                onPressed: onCleared,
                child: clearIcon,
              ),
            ),
          ],
        ),
      ],
    );
  } else {
    return Container(
      padding: largeDefaultPadding,
      child: TextFormField(
        controller: controller,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: true,
        enableInteractiveSelection: true,
        textCapitalization: .words,
        maxLines: 1,
        textAlignVertical: .center,
        decoration: InputDecoration(
          counter: const Offstage(),
          suffixIcon: controller.text.isNotEmpty
              // Clear field button
              ? IconButton(
                  padding: noPadding,
                  onPressed: onCleared,
                  icon: clearIcon,
                )
              : null,
        ),
        style: TextStyle(color: textColor),
        cursorColor: cursorColor,
        validator: validator,
        onChanged: onChanged,
      ),
    );
  }
}

// Switch with styling appropriate to platform
Widget adaptiveSwitch({
  required bool value,
  required Function(bool) onChanged,
}) {
  if (Platform.isIOS) {
    return GlassSwitch(value: value, onChanged: onChanged);
  } else {
    return Switch.adaptive(value: value, onChanged: onChanged);
  }
}

// Slider with styling appropriate to platform
Widget adaptiveSlider({
  required double value,
  required double min,
  required double max,
  required int divisions,
  required Function(double) onChanged,
}) {
  if (Platform.isIOS) {
    return GlassSlider(
      value: value,
      min: min,
      max: max,
      divisions: divisions,
      onChanged: onChanged,
    );
  } else {
    return Slider.adaptive(
      value: value,
      min: min,
      max: max,
      divisions: divisions,
      onChanged: onChanged,
    );
  }
}

// Segmented control with styling appropriate to platform
Widget adaptiveSegmentedControl({
  required String buttonTextTrue,
  required String buttonTextFalse,
  required bool groupValue,
  required Function(bool?) onValueChanged,
}) {
  if (Platform.isIOS) {
    return GlassSegmentedControl(
      segments: [
        GlassSegment(id: true, label: buttonTextTrue),
        GlassSegment(id: false, label: buttonTextFalse),
      ],
      selectedIndex: groupValue ? 0 : 1,
      onSegmentSelected: (i) => onValueChanged(i == 0),
    );
  } else {
    return SegmentedButton<bool>(
      selected: <bool>{groupValue},
      onSelectionChanged: (selected) => onValueChanged(selected.first),
      segments: <ButtonSegment<bool>>[
        ButtonSegment<bool>(value: true, label: Text(buttonTextTrue)),
        ButtonSegment<bool>(value: false, label: Text(buttonTextFalse)),
      ],
    );
  }
}

// Sliver app bar page header with effects appropriate to platform
Widget adaptivePageHeader(
  BuildContext context, {
  bool pinned = false,
  Widget? leading,
  required String title,
  List<Widget>? actions,
}) {
  return SliverAppBar(
    elevation: pinned ? 1 : 0,
    pinned: Platform.isIOS ? false : pinned,
    floating: Platform.isIOS ? false : !pinned,
    snap: Platform.isIOS ? false : !pinned,
    backgroundColor: Platform.isIOS
        ? Colors.transparent
        : Theme.of(context).scaffoldBackgroundColor,
    surfaceTintColor: Theme.of(context).scaffoldBackgroundColor,
    shadowColor: Platform.isIOS ? Colors.transparent : shadowColor,
    // Override so SystemUiOverlayStyle is always correct regardless of where
    // the SliverAppBar sits relative to the status bar during scrolling
    systemOverlayStyle: Platform.isIOS
        ? (Theme.of(context).brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark)
        : null,
    automaticallyImplyLeading: false,
    leading: leading,
    titleSpacing: 0,
    title: Container(
      margin: headerPadding,
      alignment: .centerLeft,
      child: FittedBox(
        child: Text(
          title,
          style: textStyleHeader.copyWith(
            color: Theme.of(context).textTheme.bodyLarge!.color!,
          ),
        ),
      ),
    ),
    actions: actions,
  );
}

// Nav bar action that runs a callback rather than pushing a route
class NavBarAction {
  const NavBarAction({
    required this.id,
    required this.icon,
    required this.label,
    required this.onTap,
    this.visible,
  });

  final Object id;
  final Widget icon;
  final String label;
  final VoidCallback onTap;
  // Shows and hides the action; null means always shown. A listenable rather
  // than a flag so the iOS cluster can animate without its items changing.
  final ValueListenable<bool>? visible;
}

// Navigation bar that is Material on Android and Cupertino on iOS
class PlatformAdaptiveNavBar extends StatelessWidget
    implements PreferredSizeWidget, ObstructingPreferredSizeWidget {
  const PlatformAdaptiveNavBar({
    super.key,
    required this.isPoppable,
    required this.title,
    required this.buttonTextDone,
    this.previousPageTitle,
    this.actionRoute,
    this.actionIcon,
    this.secondaryActionRoute,
    this.secondaryActionIcon,
    this.actionLabel,
    this.secondaryActionLabel,
    this.largeTitleController,
    this.extraActions = const [],
  });

  final bool isPoppable;
  final String title;
  final String buttonTextDone;
  final String? previousPageTitle;
  final Widget? actionRoute;
  final Widget? actionIcon;
  final Widget? secondaryActionRoute;
  final Widget? secondaryActionIcon;
  // Announced by screen readers; the icons carry no text of their own
  final String? actionLabel;
  final String? secondaryActionLabel;
  // Fades the iOS title in as the page header scrolls away; pages that omit
  // it show no title at all
  final GlassLargeTitleController? largeTitleController;
  // iOS only: shown ahead of the route actions in the same capsule
  final List<NavBarAction> extraActions;

  @override
  bool shouldFullyObstruct(BuildContext context) => !Platform.isIOS;

  @override
  Size get preferredSize => .fromHeight(
    Platform.isIOS
        ? navBarTopInset + _navBarButtonSize + smallSpacing
        : kToolbarHeight,
  );

  @override
  Widget build(BuildContext context) {
    final bool hasAction = actionIcon != null && actionRoute != null;
    final bool hasSecondaryAction =
        secondaryActionIcon != null && secondaryActionRoute != null;

    if (Platform.isIOS) {
      // Chrome declared as data so the shell can hoist it above the Navigator;
      // a cluster of items renders as one capsule. The padding's leading edge
      // sets the shell's inset.
      return _NavBarBounds(
        child: GlassAppBar.pinned(
          buttonSettings: _liquidGlassSettingsOf(context),
          // Scrolled-under content can't show through, as on native bars
          backdropTint: _reduceTransparency(context)
              ? Theme.of(context).scaffoldBackgroundColor
              : null,
          largeTitleController: largeTitleController,
          // Supplied as a leading item; the shell's own back button can't be tinted
          backButton: false,
          leading: isPoppable
              ? [
                  _navBarItem(
                    context,
                    id: 'back',
                    icon: Icon(
                      previousPageTitle != null
                          ? CupertinoIcons.chevron_back
                          : CupertinoIcons.xmark,
                    ),
                    label: previousPageTitle ?? buttonTextDone,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ]
              : const [],
          actions: [
            for (final NavBarAction extra in extraActions)
              ?_extraNavBarItem(context, extra),
            if (hasSecondaryAction)
              _navBarItem(
                context,
                id: 'secondaryAction',
                icon: secondaryActionIcon!,
                label: secondaryActionLabel,
                onTap: adaptiveOnPressed(
                  context,
                  route: secondaryActionRoute!,
                )!,
              ),
            if (hasAction)
              _navBarItem(
                context,
                id: 'action',
                icon: actionIcon!,
                label: actionLabel,
                onTap: adaptiveOnPressed(context, route: actionRoute!)!,
              ),
          ],
          // Ignore lists hidden in an IndexedStack, such as an unselected tab
          notificationPredicate: (notification) =>
              defaultScrollNotificationPredicate(notification) &&
              (notification.context == null ||
                  Visibility.of(notification.context!)),
          padding: navBarPadding.add(.only(top: navBarTopInset)),
          // No controller means the page opted out of a title entirely, rather
          // than wanting one pinned on screen the whole time. The color is set
          // from the app theme because CupertinoTheme's brightness does not
          // track it, which left the title white on white in light mode.
          // In the strip the pinned bar would duplicate the page's own header.
          title: largeTitleController == null || inVerticalBarStrip(context)
              ? null
              : _NavBarTitle(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                ),
          // Leading-aligned so the title gets the room left beside the items;
          // _NavBarTitle centers it on the bar again where it fits
          centerTitle: false,
          // Default 44 squashes the 46pt items, shrinking them while a dialog
          // hands the chrome back to the route
          toolbarHeight: _navBarButtonSize,
        ),
      );
    } else {
      return AppBar(
        elevation: !isPoppable ? 4.0 : null,
        title: Text(title, style: textStyleNavBar),
        actions: [
          if (hasSecondaryAction)
            adaptiveNavBarActionButton(
              context,
              icon: secondaryActionIcon!,
              semanticLabel: secondaryActionLabel ?? '',
              onPressed: adaptiveOnPressed(
                context,
                route: secondaryActionRoute!,
              ),
            ),
          if (hasAction)
            adaptiveNavBarActionButton(
              context,
              icon: actionIcon!,
              semanticLabel: actionLabel ?? '',
              onPressed: adaptiveOnPressed(context, route: actionRoute!),
            ),
        ],
      );
    }
  }
}

// Nav bar chrome item; an explicit icon color overrides the cluster's theme
GlassBarItem _navBarItem(
  BuildContext context, {
  required Object id,
  required Widget icon,
  required VoidCallback onTap,
  String? label,
}) {
  return GlassBarItem.icon(
    id: id,
    label: label,
    icon: IconTheme.merge(
      data: IconThemeData(color: CupertinoTheme.of(context).primaryColor),
      child: icon,
    ),
    onTap: onTap,
  );
}

// Nav bar item that grows in and shrinks out as its action shows and hides.
// Icons go vertical in the iPhone Duo strip, so there it is a plain icon item.
GlassBarItem? _extraNavBarItem(BuildContext context, NavBarAction action) {
  if (inVerticalBarStrip(context)) {
    if (!(action.visible?.value ?? true)) return null;
    return _navBarItem(
      context,
      id: action.id,
      icon: action.icon,
      label: action.label,
      onTap: action.onTap,
    );
  }
  final ValueListenable<bool>? visible = action.visible;
  return GlassBarItem.custom(
    id: action.id,
    label: action.label,
    onTap: () {
      if (visible?.value ?? true) action.onTap();
    },
    child: _collapsibleNavBarIcon(action.id, action.icon, visible),
  );
}

// The shell shows an item's old content until it changes identity, so each
// action reuses one content widget and animates from its listenable instead
final Map<Object, _CollapsibleNavBarIcon> _collapsibleNavBarIcons = {};

_CollapsibleNavBarIcon _collapsibleNavBarIcon(
  Object id,
  Widget icon,
  ValueListenable<bool>? visible,
) {
  final _CollapsibleNavBarIcon? cached = _collapsibleNavBarIcons[id];
  if (cached != null &&
      identical(cached.visible, visible) &&
      identical(cached.icon, icon)) {
    return cached;
  }
  return _collapsibleNavBarIcons[id] = _CollapsibleNavBarIcon(
    icon: icon,
    visible: visible,
  );
}

// Nav bar icon that grows in and shrinks out of its cluster
class _CollapsibleNavBarIcon extends StatelessWidget {
  const _CollapsibleNavBarIcon({required this.icon, required this.visible});

  final Widget icon;
  final ValueListenable<bool>? visible;

  @override
  Widget build(BuildContext context) {
    final Widget content = IconTheme.merge(
      data: IconThemeData(
        color: CupertinoTheme.of(context).primaryColor,
        size: GlassNavPinnedMetrics.iconSize,
      ),
      child: Center(child: icon),
    );
    final ValueListenable<bool>? visible = this.visible;
    if (visible == null) {
      return SizedBox(width: _navBarButtonSize, child: content);
    }
    return ValueListenableBuilder<bool>(
      valueListenable: visible,
      builder: (context, isVisible, child) => TweenAnimationBuilder<double>(
        tween: Tween<double>(end: isVisible ? 1 : 0),
        duration: longAnimationDuration,
        curve: Curves.easeInOutCubic,
        builder: (context, t, child) => ClipRect(
          child: SizedBox(
            width: _navBarButtonSize * t,
            child: OverflowBox(
              minWidth: _navBarButtonSize,
              maxWidth: _navBarButtonSize,
              child: Opacity(opacity: t, child: child),
            ),
          ),
        ),
        child: child,
      ),
      child: content,
    );
  }
}

// Marks the nav bar's bounds so its title can center on them
class _NavBarBounds extends SingleChildRenderObjectWidget {
  const _NavBarBounds({required super.child});

  @override
  RenderProxyBox createRenderObject(BuildContext context) =>
      _RenderNavBarBounds();
}

class _RenderNavBarBounds extends RenderProxyBox {}

// Nav bar title that centers on the bar where it fits, and otherwise slides
// aside within the room left between the leading and trailing items
class _NavBarTitle extends SingleChildRenderObjectWidget {
  const _NavBarTitle({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderNavBarTitle();
}

class _RenderNavBarTitle extends RenderShiftedBox {
  _RenderNavBarTitle() : super(null);

  // Keeps the title clear of the items, beyond the bar's own 8pt gap
  static const double _margin = smallSpacing;

  @override
  void performLayout() {
    final RenderBox? child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(
      constraints.loosen().deflate(
        const EdgeInsets.symmetric(horizontal: _margin),
      ),
      parentUsesSize: true,
    );
    size = constraints.constrain(Size(constraints.maxWidth, child.size.height));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final RenderBox? child = this.child;
    if (child == null) return;
    // Our place in the bar is only known once the bar is laid out
    final double maxDx = (size.width - _margin - child.size.width).clamp(
      _margin,
      size.width,
    );
    double dx = (size.width - child.size.width) / 2;
    RenderObject? bar = parent;
    while (bar != null && bar is! _RenderNavBarBounds) {
      bar = bar.parent;
    }
    if (bar is _RenderNavBarBounds) {
      final double left = localToGlobal(.zero, ancestor: bar).dx;
      dx = bar.size.width / 2 - left - child.size.width / 2;
    }
    dx = dx.clamp(_margin, maxDx);
    final Offset childOffset = Offset(
      dx,
      (size.height - child.size.height) / 2,
    );
    (child.parentData! as BoxParentData).offset = childOffset;
    context.paintChild(child, offset + childOffset);
  }
}

// Slide-up tween for the transitionUp route animation
final _slideUpTween = Tween<Offset>(
  begin: const Offset(0, 1),
  end: Offset.zero,
).chain(CurveTween(curve: Curves.easeInOutCubic));

// Navigation action handler that adapts to platform
Function()? adaptiveOnPressed(
  BuildContext context, {
  required Widget route,
  bool transitionUp = false,
}) {
  return () {
    if (Platform.isIOS) {
      Navigator.of(context).push(
        transitionUp
            ? PageRouteBuilder<void>(
                pageBuilder: (_, _, _) => route,
                transitionDuration: transitionAnimationDuration,
                reverseTransitionDuration: transitionAnimationDuration,
                transitionsBuilder: (context, animation, _, child) {
                  // Reduce Motion fades in place of the slide, as iOS does
                  return MediaQuery.disableAnimationsOf(context)
                      ? FadeTransition(opacity: animation, child: child)
                      : SlideTransition(
                          position: animation.drive(_slideUpTween),
                          child: child,
                        );
                },
              )
            : GlassPageRoute<void>(builder: (_) => route),
      );
    } else {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => route));
    }
  };
}

// Bottom nav bar that is Material on Android and Liquid Glass on iOS
class PlatformAdaptiveBottomNavBar extends StatelessWidget {
  const PlatformAdaptiveBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  final int currentIndex;
  final Function(int)? onTap;
  final List<BottomNavigationBarItem> items;

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS) {
      final Color labelColor = CupertinoColors.label.resolveFrom(context);
      final Color primaryColor = CupertinoTheme.of(context).primaryColor;
      const double tabWidth = 120;
      const double hPadding = 20;
      const double barBorderRadius = 32;
      final double barWidth = items.length * tabWidth + 2 * hPadding;

      final Widget tabBar = GlassTabBar.bottom(
        selectedIndex: currentIndex,
        onTabSelected: onTap ?? (_) {},
        tabs: items
            .map((item) => GlassTab(icon: item.icon, label: item.label))
            .toList(),
        barHeight: 58,
        verticalPadding: 0,
        iconSize: _navBarIconSize,
        horizontalPadding: 0,
        barBorderRadius: barBorderRadius,
        selectedIconColor: primaryColor,
        unselectedIconColor: labelColor,
        selectedLabelColor: primaryColor,
        unselectedLabelColor: labelColor,
        indicatorColor: primaryColor.withValues(alpha: 0.1),
        glowDuration: shortAnimationDuration,
        settings: _liquidGlassSettingsOf(context),
      );

      // In iPhone Duo's vertical strip the bar positions itself
      if (inVerticalBarStrip(context)) return tabBar;

      final bool reduceTransparency = _reduceTransparency(context);
      final Widget bar = Padding(
        padding: EdgeInsets.only(top: reduceTransparency ? 12 : 0, bottom: 24),
        child: Row(
          mainAxisAlignment: .center,
          children: [SizedBox(width: barWidth, child: tabBar)],
        ),
      );
      if (!reduceTransparency) return bar;

      // Opaque band behind the bar, as native tab bars get
      return DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(
              color: resolveGlassSolidSurfaceColor(
                context,
                override: CupertinoColors.separator,
              ),
              width: 0,
            ),
          ),
        ),
        child: bar,
      );
    } else {
      return BottomNavigationBar(
        useLegacyColorScheme: false,
        currentIndex: currentIndex,
        onTap: onTap,
        items: items,
      );
    }
  }
}

// Chrome and dialog frost, wider than iOS 27's 8 so busy content doesn't show
const double _glassFrost = 16;

// Chrome glass, passed explicitly: as globalSettings it unfrosts GlassDialog
final _liquidGlassSettings = LiquidGlassSettings(
  frost: _glassFrost,
  shadow: [BoxShadow(color: shadowColor, blurRadius: 12)],
);

// Under Reduce Transparency, chrome goes solid like native controls do
bool _reduceTransparency(BuildContext context) =>
    GlassAccessibilityData.of(context).reduceTransparency;

// Dark and Reduce Transparency chrome take the theme tint; light stays clear
LiquidGlassSettings _liquidGlassSettingsOf(BuildContext context) =>
    _reduceTransparency(context) || GlassTheme.brightnessOf(context) == .dark
    ? _liquidGlassSettings.copyWith(
        glassColor: GlassThemeData.of(context).settingsFor(context)?.glassColor,
      )
    : _liquidGlassSettings;

// Opaque tints for theme-resolved glass; chrome reads its tint from here too
final GlassThemeData reduceTransparencyGlassTheme = GlassThemeData(
  light: GlassThemeVariant.light.copyWith(
    settings: GlassThemeSettings.ios27Light.copyWith(
      glassColor: kGlassSolidSurfaceLight,
    ),
  ),
  dark: GlassThemeVariant.dark.copyWith(
    settings: GlassThemeSettings.ios27Dark.copyWith(
      glassColor: kGlassSolidSurfaceDark,
    ),
  ),
);

// Show a dialog route appropriate to platform; on iOS the glass materializes,
// since a fade can't draw glass until it ends
Future<T?> showPlatformAdaptiveDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = false,
}) {
  if (!Platform.isIOS) {
    return showAdaptiveDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: builder,
    );
  }
  return Navigator.of(context, rootNavigator: true).push<T>(
    CupertinoDialogRoute<T>(
      context: context,
      builder: builder,
      barrierDismissible: barrierDismissible,
      transitionBuilder: (context, animation, secondaryAnimation, child) =>
          GlassMaterializeTransition(
            // Finish before the closing spring's slow tail, where frost lingers
            animation: animation.drive(
              CurveTween(curve: const Interval(0.05, 1)),
            ),
            child: child,
          ),
    ),
  );
}

// Display a selector list that is Material on Android and Cupertino on iOS
Future<bool?> openPlatformAdaptiveSelectList({
  required BuildContext context,
  required String titleText,
  required String buttonTextCancel,
  required List<dynamic> itemList,
  required Widget Function(BuildContext, int) itemBuilder,
  required Widget Function(BuildContext, int) separatorBuilder,
}) async {
  if (Platform.isIOS) {
    // iOS style action sheet
    return showPlatformAdaptiveDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return _CupertinoSelectList(
          titleText: titleText,
          buttonTextCancel: buttonTextCancel,
          itemCount: itemList.length,
          itemBuilder: itemBuilder,
        );
      },
    );
  } else {
    // Scrolling dialog list
    return showPlatformAdaptiveDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return PlatformAdaptiveDialog(
          title: titleText,
          content: SizedBox(
            width: double.maxFinite,
            child: Scrollbar(
              // Item options
              child: ListView.separated(
                padding: noPadding,
                shrinkWrap: true,
                itemCount: itemList.length,
                itemBuilder: itemBuilder,
                separatorBuilder: separatorBuilder,
              ),
            ),
          ),
          actions: [
            // Cancel button
            AdaptiveDialogAction(
              text: buttonTextCancel,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        );
      },
    );
  }
}
