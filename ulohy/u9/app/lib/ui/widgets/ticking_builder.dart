import 'dart:async';

import 'package:flutter/widgets.dart';

/// Prekreslí [builder] každých [period] – aby počítadlo parkovania nezamrzlo.
class TickingBuilder extends StatefulWidget {
  const TickingBuilder({
    super.key,
    required this.builder,
    this.period = const Duration(seconds: 30),
  });

  final WidgetBuilder builder;
  final Duration period;

  @override
  State<TickingBuilder> createState() => _TickingBuilderState();
}

class _TickingBuilderState extends State<TickingBuilder> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.period, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
