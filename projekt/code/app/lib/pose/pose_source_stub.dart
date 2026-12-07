import 'pose_source.dart';

bool get isSupported => false;

PoseSource createPoseSource() =>
    throw UnsupportedError('Kamera s ML Kit je dostupná iba v Android appke.');
