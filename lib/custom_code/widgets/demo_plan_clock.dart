// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/app_events/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/flutter_flow/flutter_flow_util.dart';
import 'dart:async';
import 'package:flutter/material.dart';

class DemoPlanClock extends StatefulWidget {
  const DemoPlanClock({super.key, this.width, this.height, this.expiresAt});
  final double? width;
  final double? height;
  final DateTime? expiresAt;

  @override
  State<DemoPlanClock> createState() => _DemoPlanClockState();
}

class _DemoPlanClockState extends State<DemoPlanClock>
    with WidgetsBindingObserver {
  Timer? timer;
  void refresh() {
    final state = FFAppState();
    state.update(() => state.planClockTick = !state.planClockTick);
  }

  void schedule() {
    timer?.cancel();
    final delay = widget.expiresAt?.difference(DateTime.now());
    if (delay != null && delay > Duration.zero) {
      timer = Timer(delay, () {
        if (mounted) refresh();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    schedule();
  }

  @override
  void didUpdateWidget(DemoPlanClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expiresAt != oldWidget.expiresAt) schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refresh();
      schedule();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
