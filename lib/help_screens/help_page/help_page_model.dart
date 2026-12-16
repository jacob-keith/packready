import '/components/topic_card_widget.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/index.dart';
import 'help_page_widget.dart' show HelpPageWidget;
import 'package:expandable/expandable.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class HelpPageModel extends FlutterFlowModel<HelpPageWidget> {
  ///  State fields for stateful widgets in this page.

  // Model for TopicCard.
  late TopicCardModel topicCardModel1;
  // Model for TopicCard.
  late TopicCardModel topicCardModel2;
  // Model for TopicCard.
  late TopicCardModel topicCardModel3;
  // Model for TopicCard.
  late TopicCardModel topicCardModel4;
  // State field(s) for Expandable widget.
  late ExpandableController expandableExpandableController1;

  // State field(s) for Expandable widget.
  late ExpandableController expandableExpandableController2;

  // State field(s) for Expandable widget.
  late ExpandableController expandableExpandableController3;

  // State field(s) for Expandable widget.
  late ExpandableController expandableExpandableController4;

  // State field(s) for Expandable widget.
  late ExpandableController expandableExpandableController5;

  @override
  void initState(BuildContext context) {
    topicCardModel1 = createModel(context, () => TopicCardModel());
    topicCardModel2 = createModel(context, () => TopicCardModel());
    topicCardModel3 = createModel(context, () => TopicCardModel());
    topicCardModel4 = createModel(context, () => TopicCardModel());
  }

  @override
  void dispose() {
    topicCardModel1.dispose();
    topicCardModel2.dispose();
    topicCardModel3.dispose();
    topicCardModel4.dispose();
    expandableExpandableController1.dispose();
    expandableExpandableController2.dispose();
    expandableExpandableController3.dispose();
    expandableExpandableController4.dispose();
    expandableExpandableController5.dispose();
  }
}
