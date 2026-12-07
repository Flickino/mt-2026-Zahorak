import 'package:flutter/widgets.dart';

import 'pose_frame.dart';
import 'pose_source_stub.dart'
    if (dart.library.io) 'pose_source_mlkit.dart'
    as impl;

/// Zdroj snímok pre počítadlo: kamera + rozpoznanie postoja.
///
/// Na Androide je to kamera s Google ML Kit, vo webovom náhľade nie je
/// k dispozícii (ML Kit beží len v mobilnej appke) – vtedy zostáva simulácia.
abstract class PoseSource {
  /// Kamera s rozpoznávaním postoja je na tejto platforme dostupná.
  static bool get isSupported => impl.isSupported;

  static PoseSource create() => impl.createPoseSource();

  /// Spustí kameru a rozpoznávanie. Môže zlyhať (napr. kamera je obsadená).
  Future<void> start();

  /// Snímky s bodmi tela; `null` = na snímke nie je človek.
  Stream<PoseFrame?> get frames;

  /// Náhľad kamery s nakreslenou kostrou z [frame].
  Widget buildPreview(PoseFrame? frame);

  Future<void> stop();
}
