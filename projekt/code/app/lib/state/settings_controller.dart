import 'package:flutter/foundation.dart';

import '../data/settings_store.dart';
import '../models/app_settings.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(this._store, this._value);

  final SettingsStore _store;
  AppSettings _value;

  AppSettings get value => _value;

  Future<void> update(AppSettings value) async {
    _value = value;
    notifyListeners();
    await _store.save(value);
  }
}
