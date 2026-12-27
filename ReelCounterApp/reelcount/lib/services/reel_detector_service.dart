import 'package:flutter/services.dart';

class ReelDetectorService {
  static const _channel = MethodChannel('reelcount/tracking');

  static Future<bool> isPermissionEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('connected') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> requestPermission() => _channel.invokeMethod('settings');
}
