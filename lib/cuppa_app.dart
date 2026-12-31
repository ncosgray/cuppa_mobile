/*
 *******************************************************************************
 Package:  cuppa_mobile
 Class:    cuppa_app.dart
 Author:   Nathan Cosgray | https://www.nathanatos.com
 -------------------------------------------------------------------------------
 Copyright (c) 2017-2026 Nathan Cosgray. All rights reserved.

 This source code is licensed under the BSD-style license found in LICENSE.txt.
 *******************************************************************************
*/

// Cuppa app builder
// - Intialize globals, theme, localization

import 'package:cuppa_mobile/common/accessibility.dart';
import 'package:cuppa_mobile/common/constants.dart';
import 'package:cuppa_mobile/common/globals.dart';
import 'package:cuppa_mobile/common/local_notifications.dart';
import 'package:cuppa_mobile/common/platform_adaptive.dart';
import 'package:cuppa_mobile/common/themes.dart';
import 'package:cuppa_mobile/data/localization.dart';
import 'package:cuppa_mobile/data/prefs.dart';
import 'package:cuppa_mobile/data/provider.dart';
import 'package:cuppa_mobile/pages/timer_page.dart';

import 'dart:io' show Platform;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter_localizations/flutter_localizations.dart' as fl;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:region_settings/region_settings.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

// App initialization
Future<void> initializeApp({bool testing = false}) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Settings initialization
  await Prefs.init();
  packageInfo = await PackageInfo.fromPlatform();
  regionSettings = await RegionSettings.getSettings();
  await loadLanguageOptions();

  // Get time zone
  tz.initializeTimeZones();
  final TimezoneInfo timeZone = await FlutterTimezone.getLocalTimezone();
  tz.setLocalLocation(tz.getLocation(timeZone.identifier));

  // Initialize notifications plugin
  skipNotify = testing;
  await initializeNotifications();

  // Initialize Live Activity service
  await liveActivityService.init();

  // Register showcase for tutorial
  skipTutorial = testing;
  ShowcaseView.register();

  // Initialize Liquid Glass for iOS
  if (Platform.isIOS) {
    await Future.wait([
      LiquidGlassWidgets.initialize(),
      initializeAccessibility(),
    ]);
  }
}

// Create the app
class CuppaApp extends StatelessWidget {
  const CuppaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final Widget tree = ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: Selector<AppProvider, ({AppTheme appTheme, String appLanguage})>(
        selector: (_, provider) =>
            (appTheme: provider.appTheme, appLanguage: provider.appLanguage),
        builder: (context, settings, child) {
          // Settings from provider
          ThemeMode appThemeMode = settings.appTheme.themeMode;
          bool appThemeBlack = settings.appTheme.blackTheme;
          String appLanguage = settings.appLanguage;
          bool isSystemLanguage = appLanguage == followSystemLanguage;

          return DynamicColorBuilder(
            builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
              return MaterialApp(
                title: appName,
                debugShowCheckedModeBanner: false,
                navigatorKey: navigatorKey,
                // Configure app theme including dynamic colors if supported
                theme: createLightTheme(dynamicColors: lightDynamic),
                highContrastTheme: createLightTheme(
                  dynamicColors: lightDynamic,
                  highContrast: true,
                ),
                darkTheme: createDarkTheme(
                  dynamicColors: darkDynamic,
                  blackTheme: appThemeBlack,
                ),
                highContrastDarkTheme: createDarkTheme(
                  dynamicColors: darkDynamic,
                  blackTheme: appThemeBlack,
                  highContrast: true,
                ),
                themeMode: appThemeMode,
                // Hosts pinned nav bar chrome above the Navigator. Portrait
                // only: the shell ignores horizontal safe area insets.
                builder: Platform.isIOS
                    ? (context, child) {
                        // iPhone Duo's strip insets one side, in any posture
                        final EdgeInsets inset = MediaQuery.viewPaddingOf(
                          context,
                        );
                        final bool useShell =
                            MediaQuery.orientationOf(context) == .portrait ||
                            (inset.left > 0) != (inset.right > 0);
                        // Flutter's highContrast omits Reduce Transparency
                        return ValueListenableBuilder<bool>(
                          valueListenable: reduceTransparency,
                          builder: (context, reduce, _) {
                            final bool reduceGlass =
                                reduce || MediaQuery.highContrastOf(context);
                            // Theme stays mounted so toggling keeps nav state
                            return GlassAccessibilityScope(
                              reduceTransparency: reduceGlass,
                              child: GlassTheme(
                                data: reduceGlass
                                    ? reduceTransparencyGlassTheme
                                    : GlassThemeData.fallback(),
                                child: Overlay.wrap(
                                  child: useShell
                                      ? GlassNavigationShell(child: child!)
                                      : child!,
                                ),
                              ),
                            );
                          },
                        );
                      }
                    : null,
                // Initial route
                home: const TimerWidget(),
                // Localization
                locale: isSystemLanguage
                    ? null
                    : parseLocaleString(appLanguage),
                supportedLocales: supportedLocales,
                localizationsDelegates: [
                  AppLocalizationsDelegate(isSystemLanguage: isSystemLanguage),
                  GlobalMaterialLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                  fl.GlobalWidgetsLocalizations.delegate,
                  FallbackMaterialLocalizationsDelegate(),
                  FallbackCupertinoLocalizationsDelegate(),
                ],
                localeResolutionCallback: localeResolutionCallback,
              );
            },
          );
        },
      ),
    );
    if (Platform.isIOS) {
      return LiquidGlassWidgets.wrap(
        child: tree,
        adaptiveQuality: true,
        brightnessResolver: Theme.maybeBrightnessOf,
      );
    }
    return tree;
  }
}
