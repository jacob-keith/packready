import '/auth/firebase_auth/auth_util.dart';
import '/components/pricing_card_child2_widget.dart';
import '/components/pricing_card_child_widget.dart';
import '/components/pricing_card_widget.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/flutter_flow/custom_functions.dart' as functions;
import 'subscription_plans_widget.dart' show SubscriptionPlansWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class SubscriptionPlansModel extends FlutterFlowModel<SubscriptionPlansWidget> {
  ///  Local state fields for this page.

  bool? saving = false;

  ///  State fields for stateful widgets in this page.

  // Model for PricingCard.
  late PricingCardModel pricingCardModel1;
  // Model for PricingCard.
  late PricingCardModel pricingCardModel2;
  // Model for PricingCard.
  late PricingCardModel pricingCardModel3;

  @override
  void initState(BuildContext context) {
    pricingCardModel1 = createModel(context, () => PricingCardModel());
    pricingCardModel2 = createModel(context, () => PricingCardModel());
    pricingCardModel3 = createModel(context, () => PricingCardModel());
  }

  @override
  void dispose() {
    pricingCardModel1.dispose();
    pricingCardModel2.dispose();
    pricingCardModel3.dispose();
  }

  /// Action blocks.
  Future selectPlan(
    BuildContext context, {
    String? plan,
  }) async {
    if (saving!) {
      return;
    }
    saving = true;
    updatePage(() {});
    await actions.activateDemoPlan(
      context,
      plan!,
    );
    saving = false;
    updatePage(() {});
  }
}
