import '/components/profile_&_preferences/f_a_q_component/f_a_q_component_widget.dart';
import '/flutter_flow/flutter_flow_animations.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:math';
import 'dart:ui';
import 'f_a_q_child_widget.dart' show FAQChildWidget;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class FAQChildModel extends FlutterFlowModel<FAQChildWidget> {
  ///  Local state fields for this component.

  bool? isExpanded = false;

  ///  State fields for stateful widgets in this component.

  // Model for FAQComponent component.
  late FAQComponentModel fAQComponentModel;

  @override
  void initState(BuildContext context) {
    fAQComponentModel = createModel(context, () => FAQComponentModel());
  }

  @override
  void dispose() {
    fAQComponentModel.dispose();
  }
}
