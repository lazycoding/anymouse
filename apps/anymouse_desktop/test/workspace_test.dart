import 'package:anymouse_desktop/main.dart';
import 'package:anymouse_platform/anymouse_platform.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class FakePlatform implements AnymousePlatform {
  @override
  Future<PlatformCapabilities> getCapabilities() async {
    return const PlatformCapabilities(
      platform: 'windows',
      agentConnected: false,
      canCapture: false,
      canInject: false,
      canControlUac: false,
    );
  }
}

class UnavailablePlatform implements AnymousePlatform {
  @override
  Future<PlatformCapabilities> getCapabilities() async {
    throw MissingPluginException('Plugin unavailable');
  }
}

void main() {
  testWidgets(
    'unconnected backend disables pairing and reports actual capability',
    (tester) async {
      await tester.pumpWidget(AnymouseApp(platform: FakePlatform()));
      await tester.pumpAndSettle();
      final add = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, '添加设备'),
      );
      expect(add.onPressed, isNull);
      await tester.tap(find.text('连接诊断'));
      await tester.pumpAndSettle();
      expect(find.textContaining('原生代理：未连接'), findsOneWidget);
      expect(find.textContaining('输入捕获：未实现'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('missing plugin is handled before diagnostics is opened', (
    tester,
  ) async {
    await tester.pumpWidget(AnymouseApp(platform: UnavailablePlatform()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('连接诊断'));
    await tester.pumpAndSettle();
    expect(find.textContaining('平台接口不可用'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
