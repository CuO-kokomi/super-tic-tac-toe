import 'dart:convert';
import 'dart:io';

class Prefs {
  static Map<String, String> _cache = {};
  static File? _file;
  static bool _loaded = false;

  static Future<void> _ensureLoaded() async {
    if (_loaded) return;
    try {
      final dir = _getStorageDir();
      _file = File('$dir/super_ttt_prefs.json');
      if (await _file!.exists()) {
        final content = await _file!.readAsString();
        _cache = Map<String, String>.from(jsonDecode(content) as Map);
      }
    } catch (_) {}
    _loaded = true;
  }

  static String _getStorageDir() {
    if (Platform.isMacOS || Platform.isLinux) {
      return '${Platform.environment['HOME']}/.config/super_ttt';
    } else if (Platform.isWindows) {
      return '${Platform.environment['APPDATA']}\\super_ttt';
    } else if (Platform.isAndroid) {
      return '/data/data/com.supertictactoe.app/files';
    } else if (Platform.isIOS) {
      return '${Platform.environment['HOME']}/Documents';
    }
    return '.';
  }

  static Future<String?> get(String key) async {
    await _ensureLoaded();
    return _cache[key];
  }

  static Future<void> set(String key, String value) async {
    await _ensureLoaded();
    _cache[key] = value;
    try {
      final dir = Directory(_getStorageDir());
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      await _file!.writeAsString(jsonEncode(_cache));
    } catch (_) {}
  }
}
