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

import '/auth/firebase_auth/google_auth.dart' show googleSignInFunc;
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/services.dart' show PlatformException;

Future<void> signInPackReadyGoogle(BuildContext context) async {
  final router = GoRouter.of(context);
  router.prepareAuthEvent();
  try {
    final user = (await googleSignInFunc())?.user;
    if (user == null) return;
    logFirebaseAuthEvent(user, 'GOOGLE');
    await maybeCreateUser(user);
    if (context.mounted) context.goNamedAuth('mainscreen', true);
    return;
  } on FirebaseAuthException catch (error) {
    if (const {'popup-closed-by-user', 'cancelled-popup-request'}
        .contains(error.code)) return;
  } on PlatformException catch (error) {
    if (error.code == 'sign_in_canceled') return;
  } finally {
    router.appState.updateNotifyOnAuthChange(true);
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Google sign-in failed. Please try again.')),
    );
  }
}
