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

import 'package:cloud_functions/cloud_functions.dart';

Future<void> createDemoTemplate(String name, String activity, String starter,
    List<PackItemStruct> items) async {
  await FirebaseFunctions.instance.httpsCallable('demoEntitlements').call({
    'operation': 'template',
    'payload': {
      'name': name,
      'activity': activity,
      'starterName': starter,
      'items': items.map((item) => item.toMap()).toList()
    }
  });
}
