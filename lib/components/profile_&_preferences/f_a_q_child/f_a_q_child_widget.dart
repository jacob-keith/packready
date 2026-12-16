import '/components/profile_&_preferences/f_a_q_component/f_a_q_component_widget.dart';
import '/flutter_flow/flutter_flow_animations.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'f_a_q_child_model.dart';
export 'f_a_q_child_model.dart';

class FAQChildWidget extends StatefulWidget {
  const FAQChildWidget({
    super.key,
    this.icon,
    String? title,
    String? subtitle,
    bool? isOpen,
    bool? isLast,
    this.child,
  })  : this.title = title ?? 'Packing Defaults',
        this.subtitle = subtitle ?? 'Carry-on, 3-5 days',
        this.isOpen = isOpen ?? true,
        this.isLast = isLast ?? false;

  final Widget? icon;
  final String title;
  final String subtitle;
  final bool isOpen;
  final bool isLast;
  final Widget Function()? child;

  @override
  State<FAQChildWidget> createState() => _FAQChildWidgetState();
}

class _FAQChildWidgetState extends State<FAQChildWidget>
    with TickerProviderStateMixin {
  late FAQChildModel _model;

  final animationsMap = <String, AnimationInfo>{};

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => FAQChildModel());

    animationsMap.addAll({
      'containerOnPageLoadAnimation': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          FadeEffect(
            curve: Curves.easeOut,
            delay: 0.0.ms,
            duration: 250.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
          MoveEffect(
            curve: Curves.easeOut,
            delay: 0.0.ms,
            duration: 250.0.ms,
            begin: Offset(0.0, 0.0),
            end: Offset(0.0, 1.0),
          ),
        ],
      ),
    });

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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        wrapWithModel(
          model: _model.fAQComponentModel,
          updateCallback: () => safeSetState(() {}),
          child: FAQComponentWidget(
            question: valueOrDefault<String>(
              widget!.title,
              'Packing Defaults',
            ),
            answer: valueOrDefault<String>(
              widget!.subtitle,
              'Carry-on, 3-5 days',
            ),
            isOpen: _model.isExpanded!,
          ),
        ),
        if (_model.isExpanded ?? true)
          Container(
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
              child: Container(
                child: Builder(builder: (_) {
                  return widget.child != null
                      ? widget.child!()
                      : SizedBox.shrink();
                }),
              ),
            ),
          ).animateOnPageLoad(animationsMap['containerOnPageLoadAnimation']!),
        if (valueOrDefault<bool>(
          valueOrDefault<bool>(
            widget!.isLast,
            false,
          )
              ? false
              : true,
          false,
        ))
          Divider(
            height: 16.0,
            thickness: 1.0,
            indent: 0.0,
            endIndent: 0.0,
            color: FlutterFlowTheme.of(context).alternate,
          ),
      ],
    );
  }
}
