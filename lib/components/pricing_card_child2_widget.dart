import '/components/plan_feature_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'pricing_card_child2_model.dart';
export 'pricing_card_child2_model.dart';

class PricingCardChild2Widget extends StatefulWidget {
  const PricingCardChild2Widget({super.key});

  @override
  State<PricingCardChild2Widget> createState() =>
      _PricingCardChild2WidgetState();
}

class _PricingCardChild2WidgetState extends State<PricingCardChild2Widget> {
  late PricingCardChild2Model _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => PricingCardChild2Model());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        wrapWithModel(
          model: _model.planFeatureModel1,
          updateCallback: () => safeSetState(() {}),
          child: PlanFeatureWidget(
            text: 'AI Suggestions settings control',
            icon: Icon(
              Icons.check_rounded,
              color: FlutterFlowTheme.of(context).primary,
              size: 18.0,
            ),
          ),
        ),
        wrapWithModel(
          model: _model.planFeatureModel2,
          updateCallback: () => safeSetState(() {}),
          child: PlanFeatureWidget(
            icon: Icon(
              Icons.check_rounded,
              color: FlutterFlowTheme.of(context).primary,
              size: 18.0,
            ),
            text: 'Unlimited packing template slots',
          ),
        ),
        wrapWithModel(
          model: _model.planFeatureModel3,
          updateCallback: () => safeSetState(() {}),
          child: PlanFeatureWidget(
            icon: Icon(
              Icons.check_rounded,
              color: FlutterFlowTheme.of(context).primary,
              size: 18.0,
            ),
            text: 'Unlimited AI-powered suggestions',
          ),
        ),
        wrapWithModel(
          model: _model.planFeatureModel4,
          updateCallback: () => safeSetState(() {}),
          child: PlanFeatureWidget(
            icon: Icon(
              Icons.check_rounded,
              color: FlutterFlowTheme.of(context).primary,
              size: 18.0,
            ),
            text: 'Advanced AI customization',
          ),
        ),
        wrapWithModel(
          model: _model.planFeatureModel5,
          updateCallback: () => safeSetState(() {}),
          child: PlanFeatureWidget(
            icon: Icon(
              Icons.check_rounded,
              color: FlutterFlowTheme.of(context).primary,
              size: 18.0,
            ),
            text: 'Unlimited sharing',
          ),
        ),
        wrapWithModel(
          model: _model.planFeatureModel6,
          updateCallback: () => safeSetState(() {}),
          child: PlanFeatureWidget(
            icon: Icon(
              Icons.check_rounded,
              color: FlutterFlowTheme.of(context).primary,
              size: 18.0,
            ),
            text: 'All Free Tier features',
          ),
        ),
      ].divide(SizedBox(height: 8.0)),
    );
  }
}
