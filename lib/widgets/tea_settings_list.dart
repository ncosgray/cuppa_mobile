/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    tea_settings_list.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa tea settings list
// - Tea settings cards
// - Sort, add, and remove all buttons

import 'package:cuppa_mobile/common/colors.dart';
import 'package:cuppa_mobile/common/constants.dart';
import 'package:cuppa_mobile/common/dialogs.dart';
import 'package:cuppa_mobile/common/helpers.dart';
import 'package:cuppa_mobile/common/icons.dart';
import 'package:cuppa_mobile/common/padding.dart';
import 'package:cuppa_mobile/common/platform_adaptive.dart';
import 'package:cuppa_mobile/common/separators.dart';
import 'package:cuppa_mobile/common/text_styles.dart';
import 'package:cuppa_mobile/common/toast.dart';
import 'package:cuppa_mobile/data/localization.dart';
import 'package:cuppa_mobile/data/presets.dart';
import 'package:cuppa_mobile/data/provider.dart';
import 'package:cuppa_mobile/data/tea.dart';
import 'package:cuppa_mobile/widgets/tea_settings_card.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:provider/provider.dart';
import 'package:sliver_tools/sliver_tools.dart';

// MultiSliver containing a tea settings list
class TeaSettingsList extends StatefulWidget {
  const TeaSettingsList({
    super.key,
    this.launchAddTea = false,
    this.scrollController,
  });

  final bool launchAddTea;
  // Owned by the caller when given, e.g. to drive a nav bar title
  final ScrollController? scrollController;

  @override
  State<TeaSettingsList> createState() => TeaSettingsListState();
}

class TeaSettingsListState extends State<TeaSettingsList> {
  // State variables
  late final ScrollController _scrollController =
      widget.scrollController ?? .new();
  bool _showInfoText = false;
  bool _scrollToEnd = false;
  bool _animateTeaList = false;
  late bool _launchAddTea;

  // Initialize widget state
  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    _launchAddTea = widget.launchAddTea;
  }

  // Scroll listener for info text
  void _scrollListener() {
    if (_scrollController.offset <= -20) {
      // Threshold for showing info
      if (!_showInfoText) {
        setState(() => _showInfoText = true);
      }
    } else if (_scrollController.offset > 0) {
      // Hide info text when scrolling up through content
      if (_showInfoText) {
        setState(() => _showInfoText = false);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    if (widget.scrollController == null) _scrollController.dispose();
    super.dispose();
  }

  // Build tea settings list
  @override
  Widget build(BuildContext context) {
    int teaCount = Provider.of<AppProvider>(context, listen: false).teaCount;

    Future.delayed(Duration.zero, () {
      // Process request to show Add Tea dialog
      if (_launchAddTea && teaCount < teasMaxCount) {
        openAddTeaDialog();
      }
      _launchAddTea = false;

      // Process request to scroll to end of tea list
      if (_scrollToEnd && _scrollController.hasClients) {
        Future.delayed(longAnimationDuration).then((_) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: shortAnimationDuration,
            curve: Curves.fastOutSlowIn,
          );
        });
      }
      _scrollToEnd = false;
    });

    return Selector<AppProvider, ({bool activeTeas})>(
      selector: (_, provider) => (activeTeas: provider.activeTeas.isNotEmpty),
      builder: (context, teaData, child) => CustomScrollView(
        scrollCacheExtent: .pixels(teasMaxCount * 48),
        controller: _scrollController,
        physics: AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        slivers: [
          // Teas section header
          adaptivePageHeader(
            context,
            pinned: true,
            title: AppString.teas_title.translate(),
            // Add Tea and Sort Teas action buttons
            actions: [
              teaCount < teasMaxCount ? _addTeaAction : const SizedBox.shrink(),
              teaCount > 0 ? _sortTeasAction : const SizedBox.shrink(),
            ],
          ),
          // Tea settings info text that is revealed by pulling down
          SliverToBoxAdapter(
            child: AnimatedSize(
              duration: longAnimationDuration,
              child: AnimatedOpacity(
                duration: shortAnimationDuration,
                opacity: _showInfoText ? 1.0 : 0.0,
                child: _showInfoText
                    ? SafeArea(
                        top: false,
                        bottom: false,
                        child: Container(
                          padding: bodyPadding,
                          child: Text(
                            AppString.prefs_header.translate(),
                            style: textStyleSubtitle,
                          ),
                        ),
                      )
                    : SizedBox.shrink(),
              ),
            ),
          ),
          // Tea settings cards
          SlidableAutoCloseBehavior(
            child: SliverAnimatedPaintExtent(
              duration: longAnimationDuration,
              child: _teaSettingsList(),
            ),
          ),
          // Add Tea and Remove All buttons
          SliverToBoxAdapter(
            child: SafeArea(
              top: false,
              child: Container(
                margin: bottomSliverPadding,
                child: Row(
                  spacing: smallSpacing,
                  children: [
                    Expanded(child: _addTeaButton),
                    (teaCount > 0 && !teaData.activeTeas)
                        ? _removeAllButton
                        : const SizedBox.shrink(),
                  ],
                ),
              ),
            ),
          ),
          SliverFillRemaining(hasScrollBody: false, child: Container()),
        ],
      ),
    );
  }

  // Add Tea action
  Widget get _addTeaAction =>
      IconButton(icon: Icon(Icons.add), onPressed: openAddTeaDialog);

  // Sort Teas action
  Widget get _sortTeasAction =>
      IconButton(icon: platformSortIcon, onPressed: openSortTeasDialog);

  // Open Sort Teas dialog
  void openSortTeasDialog() {
    bool collectStats = Provider.of<AppProvider>(
      context,
      listen: false,
    ).collectStats;

    openPlatformAdaptiveSelectList(
      context: context,
      titleText: AppString.sort_title.translate(),
      buttonTextCancel: AppString.cancel_button.translate(),
      // Don't offer to sort with stats data unless stats are available
      itemList: SortBy.values
          .where((item) => collectStats || !item.statsRequired)
          .toList(),
      itemBuilder: _sortByOption,
      separatorBuilder: separatorDummy,
    );
  }

  // Sort by option
  Widget _sortByOption(BuildContext context, int index) {
    AppProvider provider = Provider.of<AppProvider>(context, listen: false);
    SortBy value = SortBy.values.elementAt(index);

    return adaptiveSelectListAction(
      action: ListTile(
        dense: true,
        // Sorting type
        title: Text(value.localizedName, style: textStyleTitle),
      ),
      onTap: () {
        // Apply new sorting and animate the tea settings list
        _animateTeaList = true;
        provider.sortTeas(sortBy: value);
        Navigator.of(context).pop(true);
      },
    );
  }

  // Reorderable list of tea settings cards
  Widget _teaSettingsList() {
    AppProvider provider = Provider.of<AppProvider>(context, listen: false);

    // Reset animate flag after a delay
    if (_animateTeaList) {
      Future.delayed(longAnimationDuration, () {
        setState(() => _animateTeaList = false);
      });
    }

    return SliverReorderableList(
      itemBuilder: _animateTeaList ? separatorDummy : _teaSettingsListItem,
      itemCount: _animateTeaList ? 0 : provider.teaCount,
      prototypeItem: _animateTeaList
          ? null
          : _insetListItem(TeaSettingsCard(tea: dummyTea, inset: false)),
      proxyDecorator: _draggableFeedback,
      onReorderStart: (_) => HapticFeedback.heavyImpact(),
      onReorderItem: (int oldIndex, int newIndex) {
        // Reorder the tea list
        provider.reorderTeas(oldIndex, newIndex);
      },
    );
  }

  // Custom draggable feedback for reorderable list
  Widget _draggableFeedback(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        boxShadow: <BoxShadow>[BoxShadow(color: shadowColor, blurRadius: 14)],
      ),
      child: child,
    );
  }

  // Tea settings list item
  Widget _teaSettingsListItem(BuildContext context, int index) {
    AppProvider provider = Provider.of<AppProvider>(context, listen: false);
    Tea tea = provider.teaList[index];

    return ReorderableDelayedDragStartListener(
      key: Key('reorder${tea.name}${tea.id}'),
      index: index,
      child: _insetListItem(
        tea.isActive
            ?
              // Don't allow deleting if timer is active
              TeaSettingsCard(tea: tea, inset: false)
            :
              // Deleteable
              _DeletableTeaCard(
                key: Key('dismiss${tea.name}${tea.id}'),
                tea: tea,
                onDismissed: () {
                  // Provide an undo option
                  int? teaIndex = provider.teaList.indexWhere(
                    (item) => item.id == tea.id,
                  );
                  Toast.show(
                    context,
                    message: AppString.undo_message.translate(
                      teaName: tea.name,
                    ),
                    actionLabel: AppString.undo_button.translate(),
                    actionIcon: undoIcon,
                    onActionPressed: () {
                      // Re-add deleted tea in its former position
                      provider.addTea(tea, atIndex: teaIndex);
                    },
                    duration: const Duration(milliseconds: 1500),
                  );

                  // Delete this from the tea list
                  provider.deleteTea(tea);
                },
              ),
      ),
    );
  }

  // Apply safe area and margin outside the dismissible so it matches the card
  Widget _insetListItem(Widget child) {
    return SafeArea(
      top: false,
      bottom: false,
      child: Padding(padding: bodyPadding, child: child),
    );
  }

  // Add tea button
  Widget get _addTeaButton => Selector<AppProvider, bool>(
    selector: (_, provider) => provider.teaCount < teasMaxCount,
    builder: (context, maxNotReached, child) => adaptiveListActionButton(
      context,
      icon: addIcon,
      label: AppString.add_tea_button.translate(),
      // Disable adding teas if there are maximum teas
      onPressed: maxNotReached ? () => openAddTeaDialog() : null,
    ),
  );

  // Open Add Tea dialog
  void openAddTeaDialog() {
    openPlatformAdaptiveSelectList(
      context: context,
      titleText: AppString.add_tea_button.translate(),
      buttonTextCancel: AppString.cancel_button.translate(),
      itemList: Presets.presetList,
      itemBuilder: _teaPresetItem,
      separatorBuilder: separatorBuilder,
    );
  }

  // Tea preset option
  Widget _teaPresetItem(BuildContext context, int index) {
    AppProvider provider = Provider.of<AppProvider>(context, listen: false);
    Preset preset = Presets.presetList[index];
    Color presetColor = preset.getColor();

    return adaptiveSelectListAction(
      action: ListTile(
        contentPadding: noPadding,
        // Preset tea icon
        leading: SizedBox.square(
          dimension: 48,
          child: preset.isCustom
              ? customPresetIcon(color: presetColor)
              : Icon(preset.getIcon(), color: presetColor, size: 24),
        ),
        // Preset tea brew time, temperature, and ratio
        title: Column(
          mainAxisAlignment: .center,
          mainAxisSize: .min,
          crossAxisAlignment: .start,
          children: [
            Text(
              preset.localizedName,
              style: textStyleSetting.copyWith(color: presetColor),
            ),
            Container(
              child: preset.isCustom
                  ? Text(
                      AppString.new_tea_default_subtext.translate(),
                      style: textStyleSettingNumber.copyWith(
                        color: presetColor,
                      ),
                    )
                  : Row(
                      mainAxisSize: .min,
                      mainAxisAlignment: .start,
                      spacing: largeSpacing,
                      children: [
                        Text(
                          formatTimer(preset.brewTime),
                          style: textStyleSettingNumber.copyWith(
                            color: presetColor,
                          ),
                        ),
                        Visibility(
                          visible: preset.brewTempDegreesC > roomTemp,
                          child: Text(
                            preset.tempDisplay(provider.useCelsius),
                            style: textStyleSettingNumber.copyWith(
                              color: presetColor,
                            ),
                          ),
                        ),
                        Text(
                          preset.ratioDisplay(provider.useCelsius),
                          style: textStyleSettingNumber.copyWith(
                            color: presetColor,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      // Add selected tea
      onTap: () {
        provider.addTea(preset.createTea(useCelsius: provider.useCelsius));
        _scrollToEnd = true;
        Navigator.of(context).pop(true);
      },
    );
  }

  // Remove all teas button
  Widget get _removeAllButton => adaptiveListActionButton(
    context,
    icon: getPlatformRemoveAllIcon(),
    isDestructiveAction: true,
    onPressed: () async {
      AppProvider provider = Provider.of<AppProvider>(context, listen: false);
      if (await showConfirmDialog(
        context: context,
        body: Text(AppString.confirm_delete.translate()),
      )) {
        // Clear tea list
        provider.clearTeaList();
      }
    },
  );
}

// Tea settings card that swipes open to reveal a delete button
class _DeletableTeaCard extends StatelessWidget {
  const _DeletableTeaCard({
    required super.key,
    required this.tea,
    required this.onDismissed,
  });

  final Tea tea;
  final VoidCallback onDismissed;

  // Width of the delete button plus its gap from the card
  static const double _buttonWidth = 72;
  static const double _buttonGap = 8;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        double extentRatio =
            ((_buttonWidth + _buttonGap) / constraints.maxWidth).clamp(0, 1);

        return Slidable(
          key: key,
          // Only one card open at a time within SlidableAutoCloseBehavior
          groupTag: TeaSettingsList,
          startActionPane: _actionPane(extentRatio, isStart: true),
          endActionPane: _actionPane(extentRatio, isStart: false),
          child: TeaSettingsCard(tea: tea, inset: false),
        );
      },
    );
  }

  // Action pane that stretches the delete button as the card slides
  ActionPane _actionPane(double extentRatio, {required bool isStart}) {
    return ActionPane(
      extentRatio: extentRatio,
      motion: const StretchMotion(),
      // Full swipe past the threshold also deletes
      dismissible: DismissiblePane(
        dismissThreshold: 0.6,
        onDismissed: onDismissed,
        dismissalDuration: shortAnimationDuration,
        resizeDuration: shortAnimationDuration,
      ),
      children: [_deleteButton(isStart: isStart)],
    );
  }

  // Delete button, matching the card shape
  Widget _deleteButton({required bool isStart}) {
    return Expanded(
      child: Padding(
        // Keep a gap on the side that faces the card
        padding: EdgeInsetsDirectional.only(
          start: isStart ? 0 : _buttonGap,
          end: isStart ? _buttonGap : 0,
        ),
        child: Builder(
          builder: (context) {
            ThemeData theme = Theme.of(context);

            return Material(
              color: theme.colorScheme.error,
              // Material 3 default card shape
              shape:
                  theme.cardTheme.shape ??
                  RoundedRectangleBorder(borderRadius: .circular(12)),
              clipBehavior: .antiAlias,
              child: InkWell(
                // Slide the card away, then collapse the row and delete
                onTap: () => Slidable.of(context)?.dismiss(
                  ResizeRequest(shortAnimationDuration, onDismissed),
                  duration: shortAnimationDuration,
                  curve: Curves.easeIn,
                ),
                child: Center(
                  child: getPlatformRemoveIcon(theme.colorScheme.onError),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
