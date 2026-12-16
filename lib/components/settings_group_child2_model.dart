import '/components/settings_switch_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import 'settings_group_child2_widget.dart' show SettingsGroupChild2Widget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class SettingsGroupChild2Model
    extends FlutterFlowModel<SettingsGroupChild2Widget> {
  ///  State fields for stateful widgets in this component.

  // Model for SettingsSwitch.
  late SettingsSwitchModel settingsSwitchModel;

  @override
  void initState(BuildContext context) {
    settingsSwitchModel = createModel(context, () => SettingsSwitchModel());
  }

  @override
  void dispose() {
    settingsSwitchModel.dispose();
  }

  /// Action blocks.
  Future toggleWeather(BuildContext context) async {
    FFAppState().weatherIntegrationEnabled =
        !(FFAppState().weatherIntegrationEnabled ?? true);
    updatePage(() {});
    if (true) {
    } else if (FFAppState().weatherIntegrationEnabled) {
      await actions.selectHomeTrip(
        context,
        FFAppState().homeSelectedTripIndex,
      );
    }
  }
}
