import 'dart:async';
import 'dart:io' show Platform;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../ui/widgets/skeleton_painter.dart';
import 'pose_frame.dart';
import 'pose_source.dart';

/// Zatiaľ iba Android – iOS by potreboval iný formát snímok a CocoaPods.
bool get isSupported => Platform.isAndroid;

PoseSource createPoseSource() => MlKitPoseSource();

/// Predná kamera → Google ML Kit Pose Detection → [PoseFrame].
///
/// Rozpoznávanie beží v telefóne, nič sa neposiela na server. Kým detektor
/// spracúva jednu snímku, ďalšie sa zahadzujú – počítadlo dostane toľko
/// snímok, koľko telefón stihne (zvyčajne 15–30 za sekundu).
class MlKitPoseSource implements PoseSource {
  final _detector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.base,
    ),
  );
  final _frames = StreamController<PoseFrame?>.broadcast();

  CameraController? _controller;
  CameraDescription? _camera;
  bool _busy = false;

  /// Rozmer snímky po otočení – v ňom ML Kit vracia súradnice bodov.
  Size? _imageSize;

  @override
  Stream<PoseFrame?> get frames => _frames.stream;

  @override
  Future<void> start() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw CameraException('noCamera', 'Telefón nemá kameru.');
    }
    // Predná kamera – cvičenec vidí sám seba a kostru, ktorú appka rozpoznala.
    final camera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );
    _camera = camera;
    _controller = controller;
    await controller.initialize();
    await controller.startImageStream(_process);
  }

  Future<void> _process(CameraImage image) async {
    if (_busy || _frames.isClosed) return;
    _busy = true;
    try {
      final input = _toInputImage(image);
      if (input == null) return;
      final poses = await _detector.processImage(input);
      if (_frames.isClosed) return;
      _frames.add(poses.isEmpty ? null : _toFrame(poses.first));
    } catch (e) {
      debugPrint('MlKitPoseSource: spracovanie snímky zlyhalo: $e');
    } finally {
      _busy = false;
    }
  }

  static const _deviceDegrees = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  InputImage? _toInputImage(CameraImage image) {
    final controller = _controller;
    final camera = _camera;
    if (controller == null || camera == null) return null;

    // O koľko treba snímku otočiť, aby bola „hore nohami“ správne –
    // podľa senzora kamery a toho, ako je telefón natočený.
    final device = _deviceDegrees[controller.value.deviceOrientation] ?? 0;
    final degrees = camera.lensDirection == CameraLensDirection.front
        ? (camera.sensorOrientation + device) % 360
        : (camera.sensorOrientation - device + 360) % 360;
    final rotation = InputImageRotationValue.fromRawValue(degrees);
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (rotation == null ||
        format != InputImageFormat.nv21 ||
        image.planes.length != 1) {
      return null;
    }

    final size = Size(image.width.toDouble(), image.height.toDouble());
    _imageSize = degrees % 180 == 0 ? size : Size(size.height, size.width);
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: size,
        rotation: rotation,
        format: format!,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  static const _types = {
    BodySide.left: {
      Joint.shoulder: PoseLandmarkType.leftShoulder,
      Joint.elbow: PoseLandmarkType.leftElbow,
      Joint.wrist: PoseLandmarkType.leftWrist,
      Joint.hip: PoseLandmarkType.leftHip,
      Joint.knee: PoseLandmarkType.leftKnee,
      Joint.ankle: PoseLandmarkType.leftAnkle,
    },
    BodySide.right: {
      Joint.shoulder: PoseLandmarkType.rightShoulder,
      Joint.elbow: PoseLandmarkType.rightElbow,
      Joint.wrist: PoseLandmarkType.rightWrist,
      Joint.hip: PoseLandmarkType.rightHip,
      Joint.knee: PoseLandmarkType.rightKnee,
      Joint.ankle: PoseLandmarkType.rightAnkle,
    },
  };

  /// Typy ML Kit → vlastný [PoseFrame], s ktorým pracuje zvyšok appky.
  PoseFrame _toFrame(Pose pose) {
    return PoseFrame({
      for (final side in _types.entries)
        side.key: {
          for (final joint in side.value.entries)
            if (pose.landmarks[joint.value] case final l?)
              joint.key: Landmark(l.x, l.y, likelihood: l.likelihood),
        },
    });
  }

  @override
  Widget buildPreview(PoseFrame? frame) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const ColoredBox(color: Colors.black);
    }
    return CameraPreview(
      controller,
      child: CustomPaint(
        painter: SkeletonPainter(
          frame: frame,
          imageSize: _imageSize,
          // Náhľad prednej kamery je zrkadlový, body z ML Kit nie.
          mirror: _camera?.lensDirection == CameraLensDirection.front,
        ),
      ),
    );
  }

  @override
  Future<void> stop() async {
    final controller = _controller;
    _controller = null;
    try {
      if (controller != null) {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
        await controller.dispose();
      }
    } catch (e) {
      debugPrint('MlKitPoseSource: zastavenie kamery zlyhalo: $e');
    }
    await _detector.close();
    await _frames.close();
  }
}
