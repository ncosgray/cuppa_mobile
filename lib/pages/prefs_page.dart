/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    prefs_page.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa Preferences page
// - Build prefs interface and interactivity

import 'package:cuppa_mobile/common/constants.dart';
import 'package:cuppa_mobile/common/dialogs.dart';
import 'package:cuppa_mobile/common/globals.dart';
import 'package:cuppa_mobile/common/local_notifications.dart';
import 'package:cuppa_mobile/common/helpers.dart';
import 'package:cuppa_mobile/common/icons.dart';
import 'package:cuppa_mobile/common/list_tiles.dart';
import 'package:cuppa_mobile/common/padding.dart';
import 'package:cuppa_mobile/common/platform_adaptive.dart';
import 'package:cuppa_mobile/common/separators.dart';
import 'package:cuppa_mobile/common/text_styles.dart';
import 'package:cuppa_mobile/data/export.dart';
import 'package:cuppa_mobile/data/localization.dart';
import 'package:cuppa_mobile/data/prefs.dart';
import 'package:cuppa_mobile/data/provider.dart';
import 'package:cuppa_mobile/data/stats.dart';
import 'package:cuppa_mobile/pages/about_page.dart';
import 'package:cuppa_mobile/pages/stats_page.dart';
import 'package:cuppa_mobile/widgets/tea_settings_list.dart';

import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

// Cuppa Preferences page
class PrefsWidget extends StatefulWidget {
  const PrefsWidget({super.key, this.launchAddTea = false});

  final bool launchAddTea;

  @override
  State<PrefsWidget> createState() => _PrefsWidgetState();
}

class _PrefsWidgetState extends State<PrefsWidget>
    with SingleTickerProviderStateMixin {
  // Navigation state
  int _navIndex = 0;
  bool _navSlideBack = false;
  late final AnimationController _navController = AnimationController(
    vsync: this,
    duration: shortAnimationDuration,
    value: 1,
  );

  // Fade each tab's header in as the iOS nav bar title. One per tab, since
  // both tab lists stay mounted and a scroll controller can drive only one.
  final List<GlassLargeTitleController>? _titleControllers = Platform.isIOS
      ? [
          GlassLargeTitleController(collapseTitleHeight: kToolbarHeight),
          GlassLargeTitleController(collapseTitleHeight: kToolbarHeight),
        ]
      : null;

  // Teas list, so the nav bar can offer its header actions once scrolled away
  final GlobalKey<TeaSettingsListState> _teaListKey = .new();
  final ValueNotifier<bool> _teasActionsVisible = .new(false);
  bool _layoutColumns = false;

  @override
  void initState() {
    super.initState();
    _titleControllers?[0].addListener(_teasScrollListener);
  }

  // Show the Teas actions while the Teas header is scrolled away
  void _teasScrollListener() {
    final GlassLargeTitleController? controller = _titleControllers?[0];
    if (controller == null) return;
    final bool visible =
        controller.collapseProgress >= 1.0 &&
        (_layoutColumns || _navIndex == 0);
    if (visible == _teasActionsVisible.value) return;
    // Rebuild too, for the iPhone Duo strip's plain icons
    setState(() => _teasActionsVisible.value = visible);
  }

  @override
  void dispose() {
    _titleControllers?[0].removeListener(_teasScrollListener);
    _teasActionsVisible.dispose();
    _navController.dispose();
    for (final controller in _titleControllers ?? []) {
      controller.dispose();
    }
    super.dispose();
  }

  // Build Prefs page
  @override
  Widget build(BuildContext context) {
    return Selector<AppProvider, ({bool collectStats, int teaCount})>(
      selector: (_, provider) =>
          (collectStats: provider.collectStats, teaCount: provider.teaCount),
      builder: (context, data, child) {
        final bool collectStats = data.collectStats;
        // Determine layout based on device size
        bool layoutColumns = getDeviceSize(context).isLargeDevice;
        if (layoutColumns != _layoutColumns) {
          _layoutColumns = layoutColumns;
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _teasScrollListener(),
          );
        }
        // Side by side columns have two headers, so the bar takes neither
        final GlassLargeTitleController? titleController = layoutColumns
            ? null
            : _titleControllers?[_navIndex];

        return adaptiveScaffold(
          appBar: PlatformAdaptiveNavBar(
            isPoppable: true,
            title: titleController == null
                ? AppString.prefs_title.translate()
                : _navIndex == 0
                ? AppString.teas_title.translate()
                : AppString.settings_title.translate(),
            largeTitleController: titleController,
            buttonTextDone: AppString.done_button.translate(),
            // Button to navigate to About page
            actionIcon: platformAboutIcon,
            actionRoute: const AboutWidget(),
            actionLabel: AppString.about_title.translate(),
            // Button to navigate to Stats page
            secondaryActionIcon: collectStats ? platformStatsIcon : null,
            secondaryActionRoute: collectStats ? const StatsWidget() : null,
            secondaryActionLabel: AppString.stats_title.translate(),
            // Add Tea and Sort Teas while the Teas header is scrolled away
            extraActions: [
              if (Platform.isIOS && data.teaCount < teasMaxCount)
                NavBarAction(
                  id: 'addTea',
                  visible: _teasActionsVisible,
                  icon: platformAddIcon,
                  label: AppString.add_tea_button.translate(),
                  onTap: () => _teaListKey.currentState?.openAddTeaDialog(),
                ),
              if (Platform.isIOS && data.teaCount > 0)
                NavBarAction(
                  id: 'sortTeas',
                  visible: _teasActionsVisible,
                  icon: platformSortIcon,
                  label: AppString.sort_title.translate(),
                  onTap: () => _teaListKey.currentState?.openSortTeasDialog(),
                ),
            ],
          ),
          body: NotificationListener<ScrollMetricsNotification>(
            onNotification: (_) {
              _refreshTitleControllers();
              return false;
            },
            child: layoutColumns
                // Arrange Teas and Settings in two columns for large screens
                ? Row(
                    children: [
                      Expanded(
                        child: TeaSettingsList(
                          key: _teaListKey,
                          launchAddTea: widget.launchAddTea,
                          scrollController:
                              _titleControllers?[0].scrollController,
                        ),
                      ),
                      Expanded(child: _otherSettingsList(pinnedHeader: true)),
                    ],
                  )
                // Use bottom nav bar with widget stack on small screens
                : SlideTransition(
                    position: _navController.drive(
                      Tween<Offset>(
                        // Determine transition direction
                        begin: _navSlideBack
                            ? const Offset(-1, 0)
                            : const Offset(1, 0),
                        end: .zero,
                      ),
                    ),
                    child: IndexedStack(
                      index: _navIndex,
                      sizing: .loose,
                      alignment: AlignmentDirectional.topStart,
                      children: [
                        TeaSettingsList(
                          key: _teaListKey,
                          launchAddTea: widget.launchAddTea,
                          scrollController:
                              _titleControllers?[0].scrollController,
                        ),
                        _otherSettingsList(),
                      ],
                    ),
                  ),
          ),
          bottomNavigationBar: layoutColumns
              ? null
              // Navigate between Teas and Settings
              : PlatformAdaptiveBottomNavBar(
                  currentIndex: _navIndex,
                  onTap: (index) {
                    if (index == _navIndex) return;
                    setState(() {
                      _navSlideBack = index < _navIndex;
                      _navIndex = index;
                    });
                    _teasScrollListener();
                    // Reduce Motion swaps tabs without sliding
                    if (!MediaQuery.disableAnimationsOf(context)) {
                      _navController.forward(from: 0);
                    }
                  },
                  items: [
                    BottomNavigationBarItem(
                      icon: navBarTeasIcon,
                      label: AppString.teas_title.translate(),
                    ),
                    BottomNavigationBarItem(
                      icon: navBarSettingsIcon,
                      label: AppString.settings_title.translate(),
                    ),
                  ],
                ),
        );
      },
    );
  }

  // A list that shrinks under its scroll offset, as when removing all teas, is
  // clamped back into range without telling the scroll controller's listeners,
  // which left the nav bar title and Teas actions showing over the header
  void _refreshTitleControllers() {
    for (final GlassLargeTitleController controller
        in _titleControllers ?? []) {
      if (controller.scrollController.hasClients) {
        // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
        controller.scrollController.notifyListeners();
      }
    }
  }

  // List of other settings with pinned header
  Widget _otherSettingsList({bool pinnedHeader = false}) => CustomScrollView(
    controller: _titleControllers?[1].scrollController,
    slivers: [
      adaptivePageHeader(
        context,
        pinned: pinnedHeader,
        title: AppString.settings_title.translate(),
      ),
      SliverToBoxAdapter(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: prefsColumnPadding,
            child: Column(
              children: [
                // Setting: teacup style selection
                _cupStyleSetting,
                // Setting: app theme selection
                _appThemeSetting,
                // Setting: show extra info on buttons
                _selectExtraInfo,
                // Setting: tea button size selection
                _buttonSizeSetting,
                // Setting: stacked timer button view
                Selector<AppProvider, bool>(
                  selector: (_, provider) =>
                      provider.teaCount > teaButtonRowMinLength &&
                      provider.cupStyle != CupStyle.none,
                  builder: (context, showStackedView, child) {
                    return Visibility(
                      visible: showStackedView,
                      child: _stackedViewSetting,
                    );
                  },
                ),
                // Setting: hide timer increment buttons
                _hideIncrementsSetting,
                listDivider,
                // Setting: use brew ratios
                _useBrewRatiosSetting,
                listDivider,
                // Setting: ring like an alarm (Android 8+ or iOS 26.1+)
                if (hasNotifyChannelSettings || hasAlarmKit)
                  _alarmNotifySetting,
                if (hasNotifyChannelSettings) _alarmSoundSetting,
                // Setting: pre-notify before brewing complete
                _preNotifySetting,
                // Setting: default to silent timer notifications
                _defaultSilentSetting,
                // Notification info and any issue warning
                Selector<AppProvider, ({bool silent, bool alarm})>(
                  selector: (_, provider) => (
                    silent: provider.silentDefault,
                    alarm: provider.alarmNotify,
                  ),
                  builder: (context, settings, child) => _NotificationLink(
                    silent: settings.silent,
                    alarm: settings.alarm,
                  ),
                ),
                listDivider,
                // Setting: collect timer usage stats
                _collectStatsSetting,
                // Tools: export/import data
                _exportImportTools,
                listDivider,
                // Setting: app language selection
                _appLanguageSetting,
                // Setting: default to Celsius or Fahrenheit
                _useCelsiusSetting,
              ],
            ),
          ),
        ),
      ),
    ],
  );

  // Setting: collect timer usage stats
  Widget get _collectStatsSetting => settingSwitch(
    title: AppString.stats_enable.translate(),
    value: Provider.of<AppProvider>(context).collectStats,
    // Save collectStats setting to prefs
    onChanged: (bool newValue) async {
      AppProvider provider = Provider.of<AppProvider>(context, listen: false);

      // Show a prompt with more information
      if (await showConfirmDialog(
        context: context,
        body: Text(
          provider.collectStats
              ? AppString.stats_confirm_disable.translate()
              : AppString.stats_confirm_enable.translate(),
        ),
        bodyExtra: Text(AppString.confirm_continue.translate()),
        isDestructiveAction: provider.collectStats,
      )) {
        // Update setting
        provider.collectStats = newValue;

        // Clear usage data if collection gets disabled
        if (!provider.collectStats) {
          await Stats.clearStats();
        }
      }
    },
  );

  // Setting: use brew ratios
  Widget get _useBrewRatiosSetting => settingSwitch(
    title: AppString.prefs_use_brew_ratios.translate(),
    value: Provider.of<AppProvider>(context).useBrewRatios,
    // Save useBrewRatios setting to prefs
    onChanged: (bool newValue) {
      Provider.of<AppProvider>(context, listen: false).useBrewRatios = newValue;
    },
  );

  // Setting: show extra info on buttons
  Widget get _selectExtraInfo => Selector<AppProvider, bool>(
    selector: (_, provider) => provider.useBrewRatios,
    builder: (context, useBrewRatios, child) => settingChevron(
      title: useBrewRatios
          ? AppString.prefs_show_extra_ratios.translate()
          : AppString.prefs_show_extra.translate(),
      onTap: () => openPlatformAdaptiveSelectList(
        context: context,
        titleText: AppString.prefs_extra_select.translate(),
        buttonTextCancel: AppString.done_button.translate(),
        itemList: ExtraInfo.values
            .where((value) => value != ExtraInfo.brewRatio || useBrewRatios)
            .toList(),
        itemBuilder: _extraInfoItem,
        separatorBuilder: separatorDummy,
      ),
    ),
  );

  // Extra info option
  Widget _extraInfoItem(BuildContext context, int index) {
    AppProvider provider = Provider.of<AppProvider>(context, listen: false);
    ExtraInfo value = ExtraInfo.values.elementAt(index);

    return Selector<AppProvider, bool>(
      selector: (_, provider) => provider.showExtraList.contains(value),
      builder: (context, isEnabled, child) => adaptiveSelectListAction(
        action: settingSwitch(
          // Extra info
          title: value.localizedName,
          value: isEnabled,
          // Save selection to prefs
          onChanged: (bool? newValue) {
            if (newValue == null) return;
            provider.toggleExtraInfo(value, newValue);
          },
        ),
        onTap: () => true,
      ),
    );
  }

  // Setting: hide timer increment buttons
  Widget get _hideIncrementsSetting => settingSwitch(
    title: AppString.prefs_hide_increments.translate(),
    subtitle: Provider.of<AppProvider>(context).hideIncrements
        ? AppString.prefs_hide_increments_info.translate()
        : null,
    value: Provider.of<AppProvider>(context).hideIncrements,
    // Save hideIncrements setting to prefs
    onChanged: (bool newValue) {
      Provider.of<AppProvider>(context, listen: false).hideIncrements =
          newValue;
    },
  );

  // Setting: pre-notify before brewing complete
  Widget get _preNotifySetting => settingSwitch(
    title: AppString.prefs_pre_notify.translate(),
    subtitle: Provider.of<AppProvider>(context).preNotify
        ? AppString.prefs_pre_notify_info.translate()
        : null,
    value: Provider.of<AppProvider>(context).preNotify,
    // Save preNotify setting to prefs
    onChanged: (bool newValue) {
      AppProvider provider = Provider.of<AppProvider>(context, listen: false);
      // ignore: cascade_invocations
      provider.preNotify = newValue;
      _updateActiveNotifications(provider);
    },
  );

  // Update any active timer notifications
  void _updateActiveNotifications(AppProvider provider) {
    for (final tea in provider.activeTeas) {
      if (tea.timerNotifyID != null && tea.brewTimeRemaining > 0) {
        sendNotification(
          tea.timerNotifyID!,
          tea.name,
          tea.brewTimeRemaining,
          silent: tea.isSilent,
          preNotify: provider.preNotify,
          alarm: provider.alarmNotify,
        );
      }
    }
  }

  // Setting: ring like an alarm when brewing is complete
  Widget get _alarmNotifySetting => settingSwitch(
    title: AppString.prefs_alarm_notify.translate(),
    subtitle: Provider.of<AppProvider>(context).alarmNotify
        ? AppString.prefs_alarm_notify_info.translate()
        : null,
    value: Provider.of<AppProvider>(context).alarmNotify,
    // Save alarmNotify setting to prefs
    onChanged: (bool newValue) {
      AppProvider provider = Provider.of<AppProvider>(context, listen: false);
      // ignore: cascade_invocations
      provider.alarmNotify = newValue;
      if (newValue) {
        createAlarmChannel();
        requestAlarmPermission();
      }
      _updateActiveNotifications(provider);
    },
  );

  // Setting: choose alarm sound in system settings
  Widget get _alarmSoundSetting => Selector<AppProvider, bool>(
    selector: (_, provider) => provider.alarmNotify,
    builder: (context, alarmNotify, child) => Visibility(
      visible: alarmNotify,
      child: settingChevron(
        title: AppString.prefs_alarm_sound.translate(),
        onTap: openAlarmChannelSettings,
      ),
    ),
  );

  // Setting: default to silent timer notifications
  Widget get _defaultSilentSetting => Selector<AppProvider, bool>(
    selector: (_, provider) => provider.hideIncrements,
    builder: (context, hideIncrements, child) {
      return settingSwitch(
        title: AppString.prefs_silent_default.translate(),
        subtitle: hideIncrements
            ? AppString.prefs_silent_default_info.translate()
            : null,
        value: Provider.of<AppProvider>(context).silentDefault,
        // Save silentDefault setting to prefs
        onChanged: (bool newValue) {
          Provider.of<AppProvider>(context, listen: false).silentDefault =
              newValue;
        },
      );
    },
  );

  // Setting: stacked timer button view
  Widget get _stackedViewSetting => settingSwitch(
    title: AppString.prefs_stacked_view.translate(),
    value: Provider.of<AppProvider>(context).stackedView,
    // Save stackedView setting to prefs
    onChanged: (bool newValue) {
      Provider.of<AppProvider>(context, listen: false).stackedView = newValue;
    },
  );

  // Setting: default to Celsius or Fahrenheit
  Widget get _useCelsiusSetting => settingSwitch(
    title: AppString.prefs_use_celsius.translate(),
    value: Provider.of<AppProvider>(context).useCelsius,
    // Save useCelsius setting to prefs
    onChanged: (bool newValue) {
      Provider.of<AppProvider>(context, listen: false).useCelsius = newValue;
    },
  );

  // Setting: teacup style selection
  Widget get _cupStyleSetting => settingList(
    context,
    title: AppString.prefs_cup_style.translate(),
    selectedItem: Provider.of<AppProvider>(context).cupStyle.localizedName,
    selectedItemImage: Provider.of<AppProvider>(context).cupStyle.image,
    itemList: CupStyle.values,
    itemBuilder: _cupStyleItem,
  );

  // Teacup style option
  Widget _cupStyleItem(BuildContext context, int index) {
    AppProvider provider = Provider.of<AppProvider>(context, listen: false);
    CupStyle value = CupStyle.values.elementAt(index);

    return settingListItem(
      context,
      // Cup style name
      title: value.localizedName,
      titleImage: value.image,
      value: value,
      groupValue: provider.cupStyle,
      // Save cupStyle to prefs
      onChanged: () {
        provider.cupStyle = value;
        Navigator.of(context).pop(true);
      },
    );
  }

  // Setting: tea button size selection
  Widget get _buttonSizeSetting => settingList(
    context,
    title: AppString.prefs_button_size.translate(),
    selectedItem: Provider.of<AppProvider>(context).buttonSize.localizedName,
    itemList: ButtonSize.values,
    itemBuilder: _buttonSizeItem,
  );

  // Button size option
  Widget _buttonSizeItem(BuildContext context, int index) {
    AppProvider provider = Provider.of<AppProvider>(context, listen: false);
    ButtonSize value = ButtonSize.values.elementAt(index);

    return settingListItem(
      context,
      // Button size name
      title: value.localizedName,
      value: value,
      groupValue: provider.buttonSize,
      // Save buttonSize to prefs
      onChanged: () {
        provider.buttonSize = value;
        Navigator.of(context).pop(true);
      },
    );
  }

  // Setting: app theme selection
  Widget get _appThemeSetting => settingList(
    context,
    title: AppString.prefs_app_theme.translate(),
    selectedItem: Provider.of<AppProvider>(context).appTheme.localizedName,
    itemList: AppTheme.values,
    itemBuilder: _appThemeItem,
  );

  // App theme option
  Widget _appThemeItem(BuildContext context, int index) {
    AppProvider provider = Provider.of<AppProvider>(context, listen: false);
    AppTheme value = AppTheme.values.elementAt(index);

    return settingListItem(
      context,
      // Theme name
      title: value.localizedName,
      value: value,
      groupValue: provider.appTheme,
      // Save appTheme to prefs
      onChanged: () {
        provider.appTheme = value;
        Navigator.of(context).pop(true);
      },
    );
  }

  // Setting: app language selection
  Widget get _appLanguageSetting => settingList(
    context,
    title: AppString.prefs_language.translate(),
    selectedItem: languageLabel(Provider.of<AppProvider>(context).appLanguage),
    itemList: languageOptions.keys.toList(),
    itemBuilder: _appLanguageItem,
  );

  // App language option
  Widget _appLanguageItem(BuildContext context, int index) {
    AppProvider provider = Provider.of<AppProvider>(context, listen: false);
    String value = languageOptions.keys.elementAt(index);

    return settingListItem(
      context,
      // Language name
      title: languageLabel(value),
      value: value,
      groupValue: provider.appLanguage,
      // Save appLanguage to prefs
      onChanged: () {
        provider.appLanguage = value;
        Navigator.of(context).pop(true);
      },
    );
  }

  // Tools: export/import data
  Widget get _exportImportTools => Align(
    alignment: .topLeft,
    child: Selector<AppProvider, bool>(
      selector: (_, provider) => provider.activeTeas.isNotEmpty,
      builder: (context, activeTeas, child) {
        return IgnorePointer(
          // Disable export/import while timer is active
          ignoring: activeTeas,
          child: Opacity(
            opacity: activeTeas ? fadeOpacity : noOpacity,
            child: ListTile(
              iconColor: Theme.of(context).colorScheme.onPrimaryContainer,
              title: Text(
                AppString.export_import.translate(),
                style: textStyleTitle,
              ),
              trailing: Row(
                mainAxisSize: .min,
                children: [
                  _exportButton,
                  const VerticalDivider(),
                  _importButton,
                ],
              ),
              contentPadding: listTilePadding,
              dense: true,
            ),
          ),
        );
      },
    ),
  );

  // Export button
  Widget get _exportButton => Builder(
    builder: (BuildContext context) {
      return IconButton(
        icon: platformExportIcon,
        onPressed: () {
          // Render location for share sheet on iPad
          RenderBox? renderBox = context.findRenderObject() as RenderBox?;
          Rect sharePositionOrigin =
              (renderBox?.localToGlobal(Offset.zero) ?? Offset.zero) &
              (renderBox?.size ?? const Size(4, 4));

          // Attempt to save an export file and report if failed
          Export.create(
            Provider.of<AppProvider>(context, listen: false),
            share: true,
            sharePositionOrigin: sharePositionOrigin,
          ).then((exported) {
            if (!exported && context.mounted) {
              showInfoDialog(
                context: context,
                message: AppString.export_failure.translate(),
              );
            }
          });
        },
      );
    },
  );

  // Import button
  Widget get _importButton => IconButton(
    icon: platformImportIcon,
    onPressed: () async {
      // Show a prompt with more information
      if (await showConfirmDialog(
        context: context,
        body: Text(AppString.confirm_import.translate()),
        bodyExtra: Text(AppString.confirm_continue.translate()),
      )) {
        // Attempt to load an export file and report the result
        if (mounted) {
          await Export.load(Provider.of<AppProvider>(context, listen: false))
              .then((imported) {
                if (mounted) {
                  showInfoDialog(
                    context: context,
                    message: imported
                        ? AppString.import_sucess.translate()
                        : AppString.import_failure.translate(),
                  );
                }
              });
        }
      }
    },
  );
}

// Notification settings info text and link, with a warning if timer alerts
// may not be heard
class _NotificationLink extends StatefulWidget {
  const _NotificationLink({required this.silent, required this.alarm});

  final bool silent;
  final bool alarm;

  @override
  State<_NotificationLink> createState() => _NotificationLinkState();
}

class _NotificationLinkState extends State<_NotificationLink> {
  NotifyIssue? _issue;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Recheck when returning from system settings
    _lifecycleListener = AppLifecycleListener(onResume: _checkIssue);
    _checkIssue();
  }

  @override
  void didUpdateWidget(_NotificationLink oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.silent != oldWidget.silent || widget.alarm != oldWidget.alarm) {
      _checkIssue();
    }
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  Future<void> _checkIssue() async {
    final NotifyIssue? issue = await checkNotifyIssue(
      silent: widget.silent,
      alarm: widget.alarm,
    );
    if (!mounted) return;
    setState(() => _issue = issue);
  }

  @override
  Widget build(BuildContext context) {
    final NotifyIssue? issue = _issue;

    // Notification settings don't affect iOS alarms
    if (hasAlarmKit && widget.alarm && !widget.silent && issue == null) {
      return const SizedBox.shrink();
    }

    return InkWell(
      child: ListTile(
        minLeadingWidth: 30,
        leading: SizedBox(
          height: double.infinity,
          child: issue == null
              ? infoIcon
              : IconTheme.merge(
                  data: .new(color: Theme.of(context).colorScheme.error),
                  child: warningIcon,
                ),
        ),
        horizontalTitleGap: 0,
        title: Text(
          issue == null
              ? AppString.prefs_notifications.translate()
              : '${issue.message} ${AppString.notify_issue_fix.translate()}',
          style: textStyleSubtitle,
        ),
        trailing: const SizedBox(height: double.infinity, child: launchIcon),
        onTap: issue == .alarmsDisabled
            ? alarmService.openSettings
            : openNotificationSettings,
        contentPadding: listTilePadding,
        dense: true,
      ),
    );
  }
}
