import '/components/instruction_step_widget.dart';
import '/components/tip_box_widget.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import 'help_packing_history_widget.dart' show HelpPackingHistoryWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class HelpPackingHistoryModel
    extends FlutterFlowModel<HelpPackingHistoryWidget> {
  ///  State fields for stateful widgets in this page.

  // Model for InstructionStep.
  late InstructionStepModel instructionStepModel1;
  // Model for InstructionStep.
  late InstructionStepModel instructionStepModel2;
  // Model for InstructionStep.
  late InstructionStepModel instructionStepModel3;
  // Model for TipBox.
  late TipBoxModel tipBoxModel;
  // Model for InstructionStep.
  late InstructionStepModel instructionStepModel4;

  @override
  void initState(BuildContext context) {
    instructionStepModel1 = createModel(context, () => InstructionStepModel());
    instructionStepModel2 = createModel(context, () => InstructionStepModel());
    instructionStepModel3 = createModel(context, () => InstructionStepModel());
    tipBoxModel = createModel(context, () => TipBoxModel());
    instructionStepModel4 = createModel(context, () => InstructionStepModel());
  }

  @override
  void dispose() {
    instructionStepModel1.dispose();
    instructionStepModel2.dispose();
    instructionStepModel3.dispose();
    tipBoxModel.dispose();
    instructionStepModel4.dispose();
  }
}
