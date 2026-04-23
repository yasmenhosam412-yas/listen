import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class SystemVolume {
  static const MethodChannel _channel = MethodChannel('com.yasmen.liste/volume');

  static Future<double> getVolume() async {
    if (kIsWeb) return 1.0;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final double? volume = await _channel.invokeMethod<double>('getVolume');
        return volume ?? 1.0;
      }
      return 1.0;
    } catch (e) {
      debugPrint("Error fetching system volume: $e");
      return 1.0;
    }
  }
}
