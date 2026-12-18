import 'package:flutter/services.dart';

import '../state/daily_goal.dart';

/// Zámok aplikácií cez natívnu službu prístupnosti (`AppLockService.kt`).
/// Mimo Androidu (web, testy) kanál neexistuje – zámok sa správa ako vypnutý.
class ChannelAppLock implements AppLock {
  static const _channel = MethodChannel('stc/app_lock');

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> update({
    required bool enabled,
    required List<String> packages,
    required String metDay,
    required int remaining,
  }) => _call<void>('update', {
    'enabled': enabled,
    'packages': packages,
    'metDay': metDay,
    'remaining': remaining,
  });

  @override
  Future<bool> isServiceEnabled() async =>
      await _call<bool>('isServiceEnabled') ?? false;

  @override
  Future<void> openServiceSettings() => _call<void>('openServiceSettings');

  @override
  Future<Map<String, String>> installedApps() async {
    final apps = await _call<Map<Object?, Object?>>('installedApps');
    return {for (final e in (apps ?? {}).entries) '${e.key}': '${e.value}'};
  }

  @override
  Future<String?> takeLockedApp() => _call<String>('takeLockedApp');
}
