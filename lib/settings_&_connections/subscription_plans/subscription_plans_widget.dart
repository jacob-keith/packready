import '/auth/firebase_auth/auth_util.dart';
import '/components/pricing_card_child2_widget.dart';
import '/components/pricing_card_child_widget.dart';
import '/components/pricing_card_widget.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/flutter_flow/custom_functions.dart' as functions;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'subscription_plans_model.dart';
export 'subscription_plans_model.dart';

class SubscriptionPlansWidget extends StatefulWidget {
  const SubscriptionPlansWidget({super.key});

  static String routeName = 'SubscriptionPlans';
  static String routePath = '/subscriptionPlans';

  @override
  State<SubscriptionPlansWidget> createState() =>
      _SubscriptionPlansWidgetState();
}

class _SubscriptionPlansWidgetState extends State<SubscriptionPlansWidget> {
  late SubscriptionPlansModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SubscriptionPlansModel());
    _model.setOnUpdate(onUpdate: () => safeSetState(() {}));

    logFirebaseEvent('screen_view',
        parameters: {'screen_name': 'SubscriptionPlans'});
    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<FFAppState>();

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        body: Column(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthUserStreamWidget(
              builder: (context) => Container(
                width: (FFAppState().planClockTick ? 1 : 0).toDouble(),
                height: 0.0,
                child: custom_widgets.DemoPlanClock(
                  width: (FFAppState().planClockTick ? 1 : 0).toDouble(),
                  height: 0.0,
                  expiresAt: currentUserDocument?.subscriptionExpiresAt,
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: FlutterFlowTheme.of(context).primaryBackground,
                shape: BoxShape.rectangle,
              ),
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(16.0, 24.0, 16.0, 24.0),
                child: Container(
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      FlutterFlowIconButton(
                        borderRadius: 8.0,
                        buttonSize: 40.0,
                        fillColor: Colors.transparent,
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: FlutterFlowTheme.of(context).primaryText,
                          size: 24.0,
                        ),
                        onPressed: () async {
                          logFirebaseEvent(
                              'SUBSCRIPTION_PLANS_IconButton_ON_TAP');
                          context.pop();
                        },
                      ),
                      Text(
                        'Subscription Plans',
                        style: FlutterFlowTheme.of(context).titleLarge.override(
                              font: GoogleFonts.manrope(
                                fontWeight: FontWeight.bold,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .titleLarge
                                    .fontStyle,
                              ),
                              letterSpacing: 0.0,
                              fontWeight: FontWeight.bold,
                              fontStyle: FlutterFlowTheme.of(context)
                                  .titleLarge
                                  .fontStyle,
                              lineHeight: 1.4,
                            ),
                      ),
                    ].divide(SizedBox(width: 16.0)),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: SingleChildScrollView(
                primary: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Container(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(24.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Color(0x1A729D54),
                                  borderRadius: BorderRadius.circular(24.0),
                                  shape: BoxShape.rectangle,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.all(32.0),
                                  child: Container(
                                    child: Stack(
                                      alignment:
                                          AlignmentDirectional(-1.0, -1.0),
                                      children: [
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.start,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 64.0,
                                              height: 64.0,
                                              decoration: BoxDecoration(
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primary,
                                                borderRadius:
                                                    BorderRadius.circular(16.0),
                                                shape: BoxShape.rectangle,
                                              ),
                                              alignment: AlignmentDirectional(
                                                  0.0, 0.0),
                                              child: Icon(
                                                Icons.auto_awesome_rounded,
                                                color: Colors.white,
                                                size: 32.0,
                                              ),
                                            ),
                                            Text(
                                              'PackReady Pro',
                                              textAlign: TextAlign.center,
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .headlineMedium
                                                  .override(
                                                    font: GoogleFonts.manrope(
                                                      fontWeight:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .headlineMedium
                                                              .fontWeight,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .headlineMedium
                                                              .fontStyle,
                                                    ),
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .primaryText,
                                                    letterSpacing: 0.0,
                                                    fontWeight:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .headlineMedium
                                                            .fontWeight,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .headlineMedium
                                                            .fontStyle,
                                                    lineHeight: 1.3,
                                                  ),
                                            ),
                                            Text(
                                              'Class project demo. No real payments.',
                                              textAlign: TextAlign.center,
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .secondaryText,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                        lineHeight: 1.6,
                                                      ),
                                            ),
                                          ].divide(SizedBox(height: 16.0)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                AuthUserStreamWidget(
                                  builder: (context) => wrapWithModel(
                                    model: _model.pricingCardModel1,
                                    updateCallback: () => safeSetState(() {}),
                                    child: PricingCardWidget(
                                      title: 'Free Tier',
                                      subtitle:
                                          'For users who need basic packing features.',
                                      popular: false,
                                      price: '\$0',
                                      period: 'mo',
                                      current: functions.effectivePlan(
                                              valueOrDefault(
                                                  currentUserDocument
                                                      ?.subscriptionPlan,
                                                  ''),
                                              currentUserDocument
                                                  ?.subscriptionExpiresAt,
                                              getCurrentTimestamp) ==
                                          'Free',
                                      saving: _model.saving,
                                      onSelect: () async {
                                        logFirebaseEvent(
                                            'SUBSCRIPTION_PLANS_PricingCard_CALLBACK');
                                        await _model.selectPlan(
                                          context,
                                          plan: 'free',
                                        );
                                      },
                                      child: () => PricingCardChildWidget(),
                                    ),
                                  ),
                                ),
                                AuthUserStreamWidget(
                                  builder: (context) => wrapWithModel(
                                    model: _model.pricingCardModel2,
                                    updateCallback: () => safeSetState(() {}),
                                    child: PricingCardWidget(
                                      title: 'Premium Monthly',
                                      subtitle:
                                          'Smart features for frequent travelers.',
                                      popular: true,
                                      price: '\$2.99',
                                      period: 'mo',
                                      current: functions.effectivePlan(
                                              valueOrDefault(
                                                  currentUserDocument
                                                      ?.subscriptionPlan,
                                                  ''),
                                              currentUserDocument
                                                  ?.subscriptionExpiresAt,
                                              getCurrentTimestamp) ==
                                          'Premium Monthly',
                                      saving: _model.saving,
                                      onSelect: () async {
                                        logFirebaseEvent(
                                            'SUBSCRIPTION_PLANS_PricingCard_CALLBACK');
                                        await _model.selectPlan(
                                          context,
                                          plan: 'monthly',
                                        );
                                      },
                                      child: () => PricingCardChild2Widget(),
                                    ),
                                  ),
                                ),
                                AuthUserStreamWidget(
                                  builder: (context) => wrapWithModel(
                                    model: _model.pricingCardModel3,
                                    updateCallback: () => safeSetState(() {}),
                                    child: PricingCardWidget(
                                      title: 'Premium Yearly',
                                      subtitle:
                                          'Smart features for frequent travelers.',
                                      popular: true,
                                      price: '\$24.99',
                                      period: '/year',
                                      current: functions.effectivePlan(
                                              valueOrDefault(
                                                  currentUserDocument
                                                      ?.subscriptionPlan,
                                                  ''),
                                              currentUserDocument
                                                  ?.subscriptionExpiresAt,
                                              getCurrentTimestamp) ==
                                          'Premium Yearly',
                                      saving: _model.saving,
                                      onSelect: () async {
                                        logFirebaseEvent(
                                            'SUBSCRIPTION_PLANS_PricingCard_CALLBACK');
                                        await _model.selectPlan(
                                          context,
                                          plan: 'yearly',
                                        );
                                      },
                                      child: () => PricingCardChild2Widget(),
                                    ),
                                  ),
                                ),
                              ].divide(SizedBox(height: 16.0)),
                            ),
                            Padding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                  0.0, 24.0, 0.0, 24.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  if (functions.effectivePlan(
                                          valueOrDefault(
                                              currentUserDocument
                                                  ?.subscriptionPlan,
                                              ''),
                                          currentUserDocument
                                              ?.subscriptionExpiresAt,
                                          getCurrentTimestamp) !=
                                      'Free')
                                    AuthUserStreamWidget(
                                      builder: (context) => Text(
                                        'Demo Premium access ends on ${dateTimeFormat("yMMMd", currentUserDocument?.subscriptionExpiresAt)}',
                                        style: FlutterFlowTheme.of(context)
                                            .labelSmall
                                            .override(
                                              font: GoogleFonts.spaceGrotesk(
                                                fontWeight:
                                                    FlutterFlowTheme.of(context)
                                                        .labelSmall
                                                        .fontWeight,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelSmall
                                                        .fontStyle,
                                              ),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondaryText,
                                              letterSpacing: 0.0,
                                              fontWeight:
                                                  FlutterFlowTheme.of(context)
                                                      .labelSmall
                                                      .fontWeight,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .labelSmall
                                                      .fontStyle,
                                              lineHeight: 1.2,
                                            ),
                                      ),
                                    ),
                                  Container(
                                    child: Visibility(
                                      visible: functions.effectivePlan(
                                              valueOrDefault(
                                                  currentUserDocument
                                                      ?.subscriptionPlan,
                                                  ''),
                                              currentUserDocument
                                                  ?.subscriptionExpiresAt,
                                              getCurrentTimestamp) !=
                                          'Free',
                                      child: AuthUserStreamWidget(
                                        builder: (context) => FFButtonWidget(
                                          onPressed: _model.saving!
                                              ? null
                                              : () async {
                                                  logFirebaseEvent(
                                                      'SUBSCRIPTION_PLANS_PAGE_Button_ON_TAP');
                                                  await _model.selectPlan(
                                                    context,
                                                    plan: 'free',
                                                  );
                                                },
                                          text: 'Cancel Subscription',
                                          options: FFButtonOptions(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    0.0, 0.0, 0.0, 0.0),
                                            iconPadding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    0.0, 0.0, 0.0, 0.0),
                                            color: FlutterFlowTheme.of(context)
                                                .primary,
                                            textStyle: TextStyle(
                                              color: Colors.white,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(8.0),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    height: 32.0,
                                  ),
                                ].divide(SizedBox(height: 8.0)),
                              ),
                            ),
                          ].divide(SizedBox(height: 24.0)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
