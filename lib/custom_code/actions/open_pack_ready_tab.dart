// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/app_events/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/auth/firebase_auth/auth_util.dart';
import '/custom_code/actions/calendar_studio.dart' show calendarSession;
import '/custom_code/widgets/pack_ready_tab_backdrop.dart';

/// Retains the outgoing tab before navigating in the tapped direction.
Future<void> openPackReadyTab(
  BuildContext context,
  String? route,
  double? direction,
) async {
  if (route != null) {
    final origin =
        route == 'PackReadyAi' ? GoRouterState.of(context).name : null;
    await PackReadyTabBackdrop.openTab(context, route, direction ?? 0);
    if (origin != null) rememberAiOrigin(origin);
  }
}

// Capture only the tab and focused object at the transition, never the page text.
String? _originOwner;
Map<String, dynamic> _origin = const {};

void rememberAiOrigin(String screen) {
  final owner = currentUserReference;
  _originOwner = owner?.path;
  final state = FFAppState();
  final index = state.homeSelectedTripIndex;
  final trips = state.homeTimelineTrips;
  final selected = (screen == 'Home' || screen == 'mainscreen') &&
          index >= 0 &&
          index < trips.length
      ? trips[index]
      : null;
  final ref = selected?.listRef;
  final ownTrip = owner != null &&
      ref != null &&
      ref.parent == PackingListsRecord.collection(owner);
  final date = ownTrip
      ? selected?.date
      : screen == 'Calendar' && calendarSession.activeUser == owner
          ? calendarSession.selected
          : null;
  _origin = {
    'originScreen': screen,
    if (ownTrip) 'selectedActivityId': ref.id,
    if (date != null)
      'selectedDate': date.toLocal().toIso8601String().split('T').first,
  };
}

Map<String, dynamic> packReadyAiContext(DocumentReference user) => {
      'screen': 'PackReadyAi',
      if (_originOwner == user.path &&
          FFAppState().packReadyShellActiveTab == 'AI')
        ..._origin,
    };
