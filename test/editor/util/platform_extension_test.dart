import 'dart:io';

import 'package:appflowy_editor/src/editor/util/platform_extension.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('platform extension', () {
    test('test safe platform judgement', () {
      if (!kIsWeb && Platform.isLinux) {
        expect(PlatformExtension.isLinux, true);
        expect(PlatformExtension.isWebOnLinux, false);
      }

      if (!kIsWeb && Platform.isWindows) {
        expect(PlatformExtension.isWindows, true);
        expect(PlatformExtension.isWebOnWindows, false);
      }

      if (!kIsWeb && Platform.isMacOS) {
        expect(PlatformExtension.isMacOS, true);
        expect(PlatformExtension.isWebOnMacOS, false);
      }
    });

    test('a test can choose the platform', () {
      try {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        expect(PlatformExtension.isAndroid, true);
        expect(PlatformExtension.isMobile, true);
        expect(PlatformExtension.isDesktop, false);
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        expect(PlatformExtension.isWindows, true);
        expect(PlatformExtension.isMobile, false);
        expect(PlatformExtension.isDesktopOrWeb, true);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });
}
