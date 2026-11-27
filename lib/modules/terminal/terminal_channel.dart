import 'package:flutter/services.dart';

/// Dart side of TerminalChannel.java (channel: com.jedplatforms.jedtoolkit/terminal).
class TerminalChannel {
  static const _channel = MethodChannel('com.jedplatforms.jedtoolkit/terminal');

  static Future<Map<String, dynamic>> _map(String method) async =>
      await _channel.invokeMapMethod<String, dynamic>(method) ??
      const <String, dynamic>{};

  static Future<Map<String, dynamic>> device() => _map('device');
  static Future<Map<String, dynamic>> battery() => _map('battery');
  static Future<Map<String, dynamic>> storage() => _map('storage');
  static Future<Map<String, dynamic>> meminfo() => _map('meminfo');
  static Future<Map<String, dynamic>> ls() => _map('ls');
  static Future<Map<String, dynamic>> uptime() => _map('uptime');
}
