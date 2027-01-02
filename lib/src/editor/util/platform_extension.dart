import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:universal_html/html.dart' show window;
import 'package:universal_platform/universal_platform.dart';

// TODO(Xazin): Refactor to honor `Theme.platform`
/// Fork patch 12: the platform, which a test can choose with
/// [debugDefaultTargetPlatformOverride], as Flutter's own widgets take it. Only
/// in debug mode: a release asks the operating system, as it did.
UniversalPlatformType get _platform {
  final chosen = kDebugMode && !kIsWeb ? debugDefaultTargetPlatformOverride : null;
  return switch (chosen) {
    null => UniversalPlatform.value,
    TargetPlatform.android => UniversalPlatformType.Android,
    TargetPlatform.iOS => UniversalPlatformType.IOS,
    TargetPlatform.macOS => UniversalPlatformType.MacOS,
    TargetPlatform.windows => UniversalPlatformType.Windows,
    TargetPlatform.linux => UniversalPlatformType.Linux,
    TargetPlatform.fuchsia => UniversalPlatformType.Fuchsia,
  };
}

extension PlatformExtension on Platform {
  static String get _webPlatform =>
      window.navigator.platform?.toLowerCase() ?? '';

  /// Returns true if the operating system is macOS and not running on Web platform.
  static bool get isMacOS => _platform == UniversalPlatformType.MacOS;

  /// Returns true if the operating system is Windows and not running on Web platform.
  static bool get isWindows => _platform == UniversalPlatformType.Windows;

  /// Returns true if the operating system is Linux and not running on Web platform.
  static bool get isLinux => _platform == UniversalPlatformType.Linux;

  /// Returns true if the operating system is iOS and not running on Web platform.
  static bool get isIOS => _platform == UniversalPlatformType.IOS;

  /// Returns true if the operating system is Android and not running on Web platform.
  static bool get isAndroid => _platform == UniversalPlatformType.Android;

  /// Returns true if the operating system is macOS and running on Web platform.
  static bool get isWebOnMacOS {
    if (!kIsWeb) {
      return false;
    }
    return _webPlatform.contains('mac') == true;
  }

  /// Returns true if the operating system is Windows and running on Web platform.
  static bool get isWebOnWindows {
    if (!kIsWeb) {
      return false;
    }
    return _webPlatform.contains('windows') == true;
  }

  /// Returns true if the operating system is Linux and running on Web platform.
  static bool get isWebOnLinux {
    if (!kIsWeb) {
      return false;
    }
    return _webPlatform.contains('linux') == true;
  }

  static bool get isDesktopOrWeb =>
      UniversalPlatform.isWeb || isDesktop;

  static bool get isDesktop => isMacOS || isWindows || isLinux;

  static bool get isMobile => isIOS || isAndroid;

  static bool get isNotMobile => !isMobile;
}
