import 'dart:async';

import 'package:flutter/material.dart';

import '../../pose/pose_analyzer.dart';
import '../../pose/pose_frame.dart';
import '../../pose/pose_source.dart';
import '../../services/camera_permission.dart';
import '../../state/workout_session.dart';

enum _CameraState {
  checking,
  denied,
  permanentlyDenied,
  starting,
  running,
  failed,
}

/// Kamera počas tréningu: povolenie, náhľad s kostrou a posielanie snímok
/// do [WorkoutSession].
///
/// Povolenie sa pýta až tu – pri štarte tréningu, keď je jasné, na čo
/// kamera slúži. Pri odmietnutí appka funguje ďalej (simulácia) a ukáže,
/// ako kameru povoliť.
class CameraView extends StatefulWidget {
  const CameraView({
    super.key,
    required this.session,
    this.landscape = false,
    this.permission = const CameraPermission(),
  });

  final WorkoutSession session;

  /// Telefón na šírku – náhľad 4 : 3 cez celú výšku obrazovky.
  final bool landscape;
  final CameraPermission permission;

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> {
  static const _analyzer = PoseAnalyzer();

  _CameraState _state = _CameraState.checking;
  PoseSource? _source;
  StreamSubscription<PoseFrame?>? _sub;
  final _frame = ValueNotifier<PoseFrame?>(null);
  late final AppLifecycleListener _lifecycle;
  String? _error;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _stop, onShow: _onShow);
    _requestAndStart();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _stop();
    _frame.dispose();
    super.dispose();
  }

  Future<void> _requestAndStart() async {
    setState(() => _state = _CameraState.checking);
    final access = await widget.permission.request();
    if (!mounted) return;
    switch (access) {
      case CameraAccess.granted:
        await _start();
      case CameraAccess.denied:
        setState(() => _state = _CameraState.denied);
      case CameraAccess.permanentlyDenied:
        setState(() => _state = _CameraState.permanentlyDenied);
    }
  }

  Future<void> _start() async {
    setState(() => _state = _CameraState.starting);
    final source = PoseSource.create();
    _source = source;
    _sub = source.frames.listen(_onFrame);
    try {
      await source.start();
      if (mounted) setState(() => _state = _CameraState.running);
    } catch (e) {
      await _stop();
      if (mounted) {
        setState(() {
          _state = _CameraState.failed;
          _error = '$e';
        });
      }
    }
  }

  void _onFrame(PoseFrame? frame) {
    _frame.value = frame;
    final metrics = frame == null ? null : _analyzer.analyze(frame);
    if (metrics == null) {
      widget.session.addMissingFrame();
    } else {
      widget.session.addFrame(metrics);
    }
  }

  /// Kamera sa pri odchode z appky uvoľní (iné appky ju môžu potrebovať).
  Future<void> _stop() async {
    await _sub?.cancel();
    _sub = null;
    final source = _source;
    _source = null;
    await source?.stop();
  }

  Future<void> _onShow() async {
    if (!mounted) return;
    // Návrat z nastavení telefónu – možno už kameru povolil.
    if (_state == _CameraState.permanentlyDenied ||
        _state == _CameraState.denied) {
      if (await widget.permission.check() == CameraAccess.granted && mounted) {
        await _start();
      }
      return;
    }
    if (_state == _CameraState.running && _source == null) {
      await _start();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: widget.landscape ? 4 / 3 : 3 / 4,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(
          color: Colors.black,
          child: switch (_state) {
            _CameraState.checking || _CameraState.starting => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
            // Appka bola na pozadí a kamera sa ešte len znova spúšťa.
            _CameraState.running when _source == null => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
            _CameraState.running => _RunningCamera(
              source: _source!,
              frame: _frame,
              session: widget.session,
            ),
            _CameraState.denied => _PermissionMessage(
              text:
                  'Bez kamery appka nevidí tvoje kliky. Obraz sa nikam '
                  'neposiela – rozpoznávanie beží len v telefóne.',
              buttonLabel: 'Povoliť kameru',
              onPressed: _requestAndStart,
            ),
            _CameraState.permanentlyDenied => _PermissionMessage(
              text:
                  'Kamera je zakázaná. Povoľ ju v nastaveniach telefónu: '
                  'Povolenia → Fotoaparát.',
              buttonLabel: 'Otvoriť nastavenia',
              onPressed: widget.permission.openSettings,
            ),
            _CameraState.failed => _PermissionMessage(
              text: 'Kameru sa nepodarilo spustiť. $_error',
              buttonLabel: 'Skúsiť znova',
              onPressed: _requestAndStart,
            ),
          },
        ),
      ),
    );
  }
}

class _RunningCamera extends StatelessWidget {
  const _RunningCamera({
    required this.source,
    required this.frame,
    required this.session,
  });

  final PoseSource source;
  final ValueNotifier<PoseFrame?> frame;
  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        // Celý záber bez orezania – cvičenec vidí presne to, čo detektor,
        // a hneď pozná, keď mu chodidlá alebo hlava vypadnú z obrazu.
        FittedBox(
          fit: BoxFit.contain,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: 300,
            child: ValueListenableBuilder<PoseFrame?>(
              valueListenable: frame,
              builder: (context, f, _) => source.buildPreview(f),
            ),
          ),
        ),
        ListenableBuilder(
          listenable: session,
          builder: (context, _) {
            final m = session.lastMetrics;
            return Stack(
              children: [
                Positioned(
                  right: 16,
                  top: 8,
                  child: Text(
                    '${session.count}',
                    style: theme.textTheme.displayLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      shadows: const [Shadow(blurRadius: 8)],
                    ),
                  ),
                ),
                if (m != null)
                  Positioned(
                    left: 12,
                    top: 12,
                    child: _Chip(
                      'Lakeť ${m.elbowAngle.round()}° · boky '
                      '${m.hipDeviation >= 0 ? '+' : ''}${m.hipDeviation.round()}°'
                      '${m.kneeAngle == null ? '' : ' · koleno ${m.kneeAngle!.round()}°'}',
                    ),
                  ),
                if (session.bodyVisible && !session.inPosition)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: _Chip(switch (session.positionProblem) {
                      PositionProblem.kneesBent =>
                        'Nohy vidím pokrčené – vystri ich, alebo polož telefón '
                            'ďalej, aby boli celé v zábere',
                      _ => 'Zaujmi polohu kliku – telo vodorovne, telefón na šírku bokom',
                    }),
                  ),
                if (!session.bodyVisible)
                  const Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: _Chip(
                      'Nevidím celé telo – polož telefón ďalej, bokom od seba',
                      warning: true,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, {this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: (warning ? Colors.red.shade900 : Colors.black).withValues(
          alpha: 0.7,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}

class _PermissionMessage extends StatelessWidget {
  const _PermissionMessage({
    required this.text,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String text;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              color: Colors.white70,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
          ],
        ),
      ),
    );
  }
}
