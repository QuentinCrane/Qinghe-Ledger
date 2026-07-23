import 'package:flutter/services.dart';

class PlatformStorage {
  static const MethodChannel _channel = MethodChannel('qinghe/storage');

  Future<String> read() async {
    return await _channel.invokeMethod<String>('readData') ?? '';
  }

  Future<void> write(String data) {
    return _channel.invokeMethod<void>('writeData', {'data': data});
  }

  Future<String?> exportFile(String data) {
    return _channel.invokeMethod<String>('exportBackup', {'data': data});
  }

  Future<String?> exportText({
    required String data,
    required String fileName,
    String mimeType = 'text/plain',
  }) {
    return _channel.invokeMethod<String>('exportDocument', {
      'data': data,
      'fileName': fileName,
      'mimeType': mimeType,
    });
  }

  Future<String?> importFile() {
    return _channel.invokeMethod<String>('importBackup');
  }

  Future<Map<dynamic, dynamic>?> importStatementFile() {
    return _channel.invokeMethod<Map<dynamic, dynamic>>('importStatement');
  }

  Future<String> getLauncherIcon() async {
    return await _channel.invokeMethod<String>('getLauncherIcon') ?? 'default';
  }

  Future<void> setLauncherIcon(String iconId) {
    return _channel.invokeMethod<void>('setLauncherIcon', {'iconId': iconId});
  }
}
