import 'package:anymouse_platform/anymouse_platform.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.anymouse/platform');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('capability query uses the native contract and fails closed', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'getCapabilities');
      return <String, Object>{'platform': 'windows'};
    });
    final result = await const MethodChannelAnymousePlatform()
        .getCapabilities();
    expect(result.platform, 'windows');
    expect(result.agentConnected, isFalse);
    expect(result.canCapture, isFalse);
    expect(result.canInject, isFalse);
    expect(result.canControlUac, isFalse);
  });

  test('empty native response is reported as failure', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    await expectLater(
      const MethodChannelAnymousePlatform().getCapabilities(),
      throwsStateError,
    );
  });
}
