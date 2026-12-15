import 'package:flutter/services.dart';

/// Stav Nothing Glyph na telefóne.
class GlyphStatus {
  const GlyphStatus({
    this.device,
    this.connected = false,
    this.registered = false,
    this.sessionOpen = false,
    this.error,
  });

  factory GlyphStatus.fromMap(Map<Object?, Object?> m) => GlyphStatus(
    device: m['device'] as String?,
    connected: m['connected'] == true,
    registered: m['registered'] == true,
    sessionOpen: m['sessionOpen'] == true,
    error: m['error'] as String?,
  );

  /// Kód zariadenia v Glyph SDK (napr. „25111“ = Phone (4a)), null = bez Glyph.
  final String? device;
  final bool connected;
  final bool registered;
  final bool sessionOpen;
  final String? error;

  /// Glyph sa dá práve ovládať.
  bool get ready => registered && sessionOpen;

  static const none = GlyphStatus();
}

/// Signály zariadenia: Glyph svetlá, blesk, vibrácie (natívny kanál).
abstract class DeviceSignals {
  Future<GlyphStatus> glyphStatus();

  /// Otvorí reláciu Glyph (len appka v popredí) – vráti, či sa podarilo.
  Future<bool> glyphOpen();
  Future<void> glyphClose();

  /// Glyph ako ukazovateľ priebehu 0–100 %.
  Future<bool> glyphProgress(int percent);

  /// Glyph bliká (dýcha) – [cycles] opakovaní po [periodMs].
  Future<bool> glyphBlink({int periodMs = 700, int cycles = 20});
  Future<void> glyphOff();

  /// Záloha pre telefóny bez Glyph: blikne bleskom fotoaparátu.
  Future<bool> torchBlink({int times = 6});

  /// Vibrácie: striedavo pauza/vibrácia v ms.
  Future<void> vibrate(List<int> pattern);
}

class ChannelDeviceSignals implements DeviceSignals {
  const ChannelDeviceSignals();

  static const _channel = MethodChannel('zaparkoval/signals');

  /// Na iOS / v testoch kanál neexistuje – tvárime sa, že nič nie je.
  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<GlyphStatus> glyphStatus() async {
    final m = await _call<Map<Object?, Object?>>('glyphStatus');
    return m == null ? GlyphStatus.none : GlyphStatus.fromMap(m);
  }

  @override
  Future<bool> glyphOpen() async => await _call<bool>('glyphOpen') ?? false;

  @override
  Future<void> glyphClose() => _call<void>('glyphClose');

  @override
  Future<bool> glyphProgress(int percent) async =>
      await _call<bool>('glyphProgress', {'percent': percent}) ?? false;

  @override
  Future<bool> glyphBlink({int periodMs = 700, int cycles = 20}) async =>
      await _call<bool>('glyphBlink', {
        'periodMs': periodMs,
        'cycles': cycles,
      }) ??
      false;

  @override
  Future<void> glyphOff() => _call<void>('glyphOff');

  @override
  Future<bool> torchBlink({int times = 6}) async =>
      await _call<bool>('torchBlink', {'times': times}) ?? false;

  @override
  Future<void> vibrate(List<int> pattern) =>
      _call<void>('vibrate', {'pattern': pattern});
}
