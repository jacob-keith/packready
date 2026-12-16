import '/components/settings_switch_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'settings_group_child2_model.dart';
export 'settings_group_child2_model.dart';

class SettingsGroupChild2Widget extends StatefulWidget {
  const SettingsGroupChild2Widget({super.key});

  @override
  State<SettingsGroupChild2Widget> createState() =>
      _SettingsGroupChild2WidgetState();
}

class _SettingsGroupChild2WidgetState extends State<SettingsGroupChild2Widget> {
  late SettingsGroupChild2Model _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SettingsGroupChild2Model());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<FFAppState>();

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          child: wrapWithModel(
            model: _model.settingsSwitchModel,
            updateCallback: () => safeSetState(() {}),
            child: SettingsSwitchWidget(
              active: FFAppState().weatherIntegrationEnabled,
              icon: Icon(
                Icons.thermostat_rounded,
                color: FlutterFlowTheme.of(context).primary,
                size: 18.0,
              ),
              label: 'Weather Integration',
              isLast: false,
              onReminderToggle: () async {
                logFirebaseEvent('SETTINGS_GROUP_CHILD2_SettingsSwitch_CAL');
                await _model.toggleWeather(context);
              },
            ),
          ),
        ),
      ],
    );
  }
}
