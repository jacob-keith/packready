import '/components/switch_component4_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'settings_switch_model.dart';
export 'settings_switch_model.dart';

class SettingsSwitchWidget extends StatefulWidget {
  const SettingsSwitchWidget({
    super.key,
    bool? locked,
    bool? active,
    this.icon,
    String? label,
    bool? isLast,
    required this.onReminderToggle,
    bool? aiPreference,
  })  : this.locked = locked ?? false,
        this.active = active ?? true,
        this.label = label ?? 'Daily Reminders',
        this.isLast = isLast ?? false,
        this.aiPreference = aiPreference ?? false;

  final bool locked;
  final bool active;
  final Widget? icon;
  final String label;
  final bool isLast;
  final Future Function()? onReminderToggle;
  final bool aiPreference;

  @override
  State<SettingsSwitchWidget> createState() => _SettingsSwitchWidgetState();
}

class _SettingsSwitchWidgetState extends State<SettingsSwitchWidget> {
  late SettingsSwitchModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SettingsSwitchModel());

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
        Container(
          child: Stack(
            alignment: AlignmentDirectional(0.0, 0.0),
            children: [
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Row(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 36.0,
                      height: 36.0,
                      decoration: BoxDecoration(
                        color: FlutterFlowTheme.of(context).alternate,
                        borderRadius: BorderRadius.circular(8.0),
                        shape: BoxShape.rectangle,
                      ),
                      alignment: AlignmentDirectional(0.0, 0.0),
                      child: widget!.icon!,
                    ),
                    Expanded(
                      flex: 1,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment:
                            (FFMainAxisAlignment.start).flutterValue,
                        crossAxisAlignment:
                            (FFCrossAxisAlignment.start).flutterValue,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            valueOrDefault<String>(
                              widget!.label,
                              'Daily Reminders',
                            ),
                            style: FlutterFlowTheme.of(context)
                                .bodyMedium
                                .override(
                                  font: GoogleFonts.inter(
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontStyle,
                                  ),
                                  color: FlutterFlowTheme.of(context).primary,
                                  letterSpacing: 0.0,
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontStyle,
                                  lineHeight: 1.6,
                                ),
                          ),
                          if (widget!.locked && widget!.aiPreference)
                            Text(
                              'Premium feature',
                              style: FlutterFlowTheme.of(context)
                                  .labelSmall
                                  .override(
                                    font: GoogleFonts.spaceGrotesk(
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .labelSmall
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .labelSmall
                                          .fontStyle,
                                    ),
                                    letterSpacing: 0.0,
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .labelSmall
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .labelSmall
                                        .fontStyle,
                                  ),
                            ),
                        ],
                      ),
                    ),
                    if (widget!.aiPreference)
                      Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment:
                            (FFMainAxisAlignment.start).flutterValue,
                        crossAxisAlignment:
                            (FFCrossAxisAlignment.center).flutterValue,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          if (widget!.locked)
                            Icon(
                              Icons.lock_outline,
                              size: 16.0,
                            ),
                          Container(
                            width: 60.0,
                            height: 48.0,
                            child: custom_widgets.AiPreferenceToggle(
                              width: 60.0,
                              height: 48.0,
                              locked: widget!.locked,
                            ),
                          ),
                        ],
                      ),
                    if (widget!.aiPreference == false)
                      wrapWithModel(
                        model: _model.switchModel,
                        updateCallback: () => safeSetState(() {}),
                        child: SwitchComponent4Widget(
                          label: '',
                          labelPresent: false,
                          variant: 'iOS',
                          active: valueOrDefault<bool>(
                            widget!.active,
                            true,
                          ),
                          onToggle: () async {
                            logFirebaseEvent(
                                'SETTINGS_SWITCH_COMP_Switch_CALLBACK');
                            await widget.onReminderToggle?.call();
                          },
                        ),
                      ),
                  ].divide(SizedBox(width: 16.0)),
                ),
              ),
              if (widget!.locked)
                InkWell(
                  splashColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  onTap: () async {
                    logFirebaseEvent('SETTINGS_SWITCH_COMP_Container_ON_TAP');
                    await widget.onReminderToggle?.call();
                  },
                  child: Container(
                    width: double.infinity,
                    height: 72.0,
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (valueOrDefault<bool>(
          valueOrDefault<bool>(
            widget!.isLast,
            false,
          )
              ? false
              : true,
          true,
        ))
          Divider(
            height: 16.0,
            thickness: 1.0,
            indent: 52.0,
            endIndent: 0.0,
            color: FlutterFlowTheme.of(context).alternate,
          ),
      ],
    );
  }
}
