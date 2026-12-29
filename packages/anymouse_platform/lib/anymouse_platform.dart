import 'package:flutter/services.dart';

class PlatformCapabilities {
  const PlatformCapabilities({
    required this.platform,
    required this.agentConnected,
    required this.canCapture,
    required this.canInject,
    required this.canControlUac,
  });

  factory PlatformCapabilities.fromMap(Map<Object?, Object?> map) {
    return PlatformCapabilities(
      platform: map['platform'] as String? ?? 'unknown',
      agentConnected: map['agentConnected'] == true,
      canCapture: map['canCapture'] == true,
      canInject: map['canInject'] == true,
      canControlUac: map['canControlUac'] == true,
    );
  }

  final String platform;
  final bool agentConnected;
  final bool canCapture;
  final bool canInject;
  final bool canControlUac;
}

abstract class AnymousePlatform {
  Future<PlatformCapabilities> getCapabilities();
}

class MethodChannelAnymousePlatform implements AnymousePlatform {
  const MethodChannelAnymousePlatform();

  static const _channel = MethodChannel('dev.anymouse/platform');

  @override
  Future<PlatformCapabilities> getCapabilities() async {
    final map = await _channel.invokeMapMethod<Object?, Object?>(
      'getCapabilities',
    );
    if (map == null) {
      throw StateError('平台插件未返回能力信息');
    }
    return PlatformCapabilities.fromMap(map);
  }
}
